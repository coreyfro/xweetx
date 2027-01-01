"""What the "trained" Python learns from: starting, importing, parsing, text, objects. bench.py's own four loops are
left out on purpose, so that it can't win by having practised the exam. Only modules that need no compiled part."""
import argparse, ast, collections, configparser, dataclasses, enum, functools, inspect, io, json, logging
import pprint, re, string, textwrap, tokenize

src = open(argparse.__file__.replace('.pyc', '.py')).read()
for _ in range(3):
    ast.dump(ast.parse(src))
    compile(src, 'x', 'exec')
collections.deque(tokenize.generate_tokens(io.StringIO(src).readline), 0)
for _ in range(20):
    json.loads(json.dumps({str(i): [i, i * 1.5, str(i)] for i in range(1000)}))
for m in re.finditer(r'\b(def|class)\s+(\w+)', src * 4):
    m.group(2).upper()


@dataclasses.dataclass
class Item:
    number: int
    name: str = 'x'


items = [Item(i, str(i)) for i in range(20000)]
items.sort(key=lambda item: item.name)
collections.Counter(item.name[0] for item in items)
textwrap.fill(src[:20000])
pprint.pformat(list(range(3000)))
numbers, n = [], 1
for _ in range(60000):
    n = n * 48271 % 2147483647
    numbers.append(n / 2147483647)
numbers.sort()
