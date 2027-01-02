# shellcheck shell=bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Two commands for a thin laptop with AMD's Strix Halo that serves a language model for hours. Load them with
#     source strix-halo-llm.sh
#
#     setup_llm_perf [GHZ] [DEGREES]   (2.0 and 85) the processor held at GHZ, so that the graphics chip, which does
#                                      most of a model's work, gets the power; the whole chip held at DEGREES
#     restore_llm_perf                 everything back to normal
#
# A restart undoes it too. Needs sudo, and ryzenadj for the temperature. Measure with heat-test.py.
#
# Why "passive": with the kernel's usual way (amd_pstate "active") the chip ran at 3.5 GHz although its limit said 2.0.

LLM_SYS=${LLM_SYS:-/sys}        # another folder, for a test
LLM_SUDO=${LLM_SUDO-sudo}

# _llm_set VALUE FILE...: write VALUE into each FILE that exists; say so if one refuses
_llm_set() {
    local value=$1 file
    shift
    for file in "$@"; do
        [ -e "$file" ] || continue
        echo "$value" | $LLM_SUDO tee "$file" > /dev/null || echo "  refused: $value > $file"
    done
}

# _llm_limits DEGREES MILLIWATTS
_llm_limits() {
    local tool
    tool=$(command -v ryzenadj || echo "$HOME/.local/bin/ryzenadj")
    [ -x "$tool" ] || { echo "  no ryzenadj: the temperature limit stays as it is"; return; }
    $LLM_SUDO "$tool" --tctl-temp="$1" --stapm-limit="$2" --fast-limit="$2" --slow-limit="$2" > /dev/null ||
        echo "  ryzenadj refused the limits"
}

setup_llm_perf() {
    local ghz=${1:-2.0} degrees=${2:-85} khz cpu=$LLM_SYS/devices/system/cpu n
    khz=$(awk -v g="$ghz" 'BEGIN { printf "%d", g * 1000000 }')
    if [ "$khz" -lt 600000 ] || [ "$khz" -gt 5000000 ] || [ "$degrees" -lt 60 ] || [ "$degrees" -gt 95 ]; then
        echo "usage: setup_llm_perf [GHZ 0.6 to 5.0] [DEGREES 60 to 95]"
        return 2
    fi
    for n in {1..7}; do _llm_set 1 "$cpu/cpu$n/online"; done        # eight cores are plenty here
    _llm_set off "$cpu/smt/control"
    for n in {8..31}; do _llm_set 0 "$cpu/cpu$n/online"; done
    _llm_set passive "$cpu/amd_pstate/status"
    for n in {0..7}; do
        _llm_set powersave "$cpu/cpufreq/policy$n/scaling_governor"
        _llm_set "$khz" "$cpu/cpufreq/policy$n/scaling_min_freq" "$cpu/cpufreq/policy$n/scaling_max_freq"
    done
    _llm_set auto "$LLM_SYS"/class/drm/card[0-9]/device/power_dpm_force_performance_level
    _llm_limits "$degrees" 80000
    echo "Model mode: 8 cores at $ghz GHz, at most $degrees C."
}

restore_llm_perf() {
    local cpu=$LLM_SYS/devices/system/cpu n policy
    _llm_set on "$cpu/smt/control"
    for n in {1..31}; do _llm_set 1 "$cpu/cpu$n/online"; done
    _llm_set active "$cpu/amd_pstate/status"
    for policy in "$cpu"/cpufreq/policy*; do
        _llm_set powersave "$policy/scaling_governor"
        _llm_set balance_performance "$policy/energy_performance_preference"
        _llm_set "$(cat "$policy/cpuinfo_max_freq")" "$policy/scaling_max_freq"
        _llm_set "$(cat "$policy/cpuinfo_min_freq")" "$policy/scaling_min_freq"
    done
    _llm_set 1 "$cpu/cpufreq/boost"
    _llm_set auto "$LLM_SYS"/class/drm/card[0-9]/device/power_dpm_force_performance_level
    _llm_limits 95 90000
    echo "Back to normal."
}
