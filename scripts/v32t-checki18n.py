#!/usr/bin/env python3
"""Check that the Spanish and French pages keep pace with the English ones.

    python3 -I scripts/v32t-checki18n.py [ROOT]   (make i18ncheck runs it)

A page NAME.md that has a translation has both, NAME.es.md (Spanish) and NAME.fr.md (French),
beside it. For each such page this checks:
  - the language line: in the English page, within its first five lines,
        **English** | [Español](NAME.es.md) | [Français](NAME.fr.md) <!-- langlinks -->
    and as the first line of each translation, with its own language in bold;
  - the translation has the same headings, level by level, and the same number of fenced code
    blocks as the English page (a heading or a code block added in one language only is the
    usual sign that a change was not carried over);
  - every relative link of a translation leads to a file that exists, and a link to a page that
    has a translation in that language goes to the translation (links stay within the language);
  - no translation is left without its English page.
It prints one line per problem and exits 1 if there is any. ROOT defaults to the folder above
the one this script is in.
"""
import os
import re
import sys

LANGS = [('en', 'English'), ('es', 'Español'), ('fr', 'Français')]
SKIP_DIRS = {'.git', '.github', 'build', 'bin', 'dist', 'out', 'deps', 'tools', '__pycache__'}
TRANSLATED = re.compile(r'\.(es|fr)\.md$')
FENCE = re.compile(r'^ {0,3}(`{3,}|~{3,})')
HEADING = re.compile(r'^ {0,3}(#{1,6})\s')
LINK = re.compile(r'\]\(([^)\s]+)\)')
TAG = ' <!-- langlinks -->'


def page(base, lang):
    return base + '.md' if lang == 'en' else base + '.' + lang + '.md'


def switcher(base, cur):
    name = os.path.basename(base)
    parts = []
    for lang, label in LANGS:
        parts.append('**%s**' % label if lang == cur else '[%s](%s)' % (label, page(name, lang)))
    return ' | '.join(parts) + TAG


def scan(path):
    """The heading levels (in order), the number of fenced code blocks and the links outside code."""
    levels, blocks, links, fence = [], 0, [], None
    with open(path, encoding='utf-8') as f:
        for line in f:
            m = FENCE.match(line)
            if fence is None:
                if m:
                    fence, blocks = m.group(1), blocks + 1
                    continue
                h = HEADING.match(line)
                if h:
                    levels.append(len(h.group(1)))
                if TAG not in line:                # the language line links the other languages
                    links.extend(LINK.findall(re.sub(r'`[^`]*`', '', line)))
            elif m and m.group(1)[0] == fence[0] and len(m.group(1)) >= len(fence) \
                    and not line.strip().strip(fence[0]):
                fence = None
    return levels, blocks, links


def check_links(path, lang, links, root, problems):
    here = os.path.dirname(path)
    rel = os.path.relpath(path, root)
    for target in links:
        if re.match(r'^[a-z][a-z0-9+.-]*:', target) or target.startswith('#'):
            continue
        file = target.split('#', 1)[0]
        if not file:
            continue
        dest = os.path.normpath(os.path.join(here, file))
        if not os.path.exists(dest):
            problems.append('%s: link to %s: no such file' % (rel, target))
            continue
        if lang != 'en' and dest.endswith('.md') and not TRANSLATED.search(dest):
            tr = dest[:-3] + '.' + lang + '.md'
            if os.path.exists(tr):
                problems.append('%s: link to %s should go to its translation %s'
                                % (rel, target, os.path.relpath(tr, here)))


def main():
    root = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else \
        os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    problems, pages = [], 0
    for d, dirs, files in os.walk(root):
        dirs[:] = sorted(x for x in dirs if x not in SKIP_DIRS)
        names = set(files)
        for f in sorted(files):
            if not f.endswith('.md'):
                continue
            rel = os.path.relpath(os.path.join(d, f), root)
            m = TRANSLATED.search(f)
            if m:
                if f[:m.start()] + '.md' not in names:
                    problems.append('%s: no English page %s.md beside it' % (rel, f[:m.start()]))
                continue
            base = os.path.join(d, f[:-3])
            if not any(os.path.exists(page(base, l)) for l, _ in LANGS[1:]):
                continue                       # an English-only page
            pages += 1
            en = None
            for lang, _ in LANGS:
                p = page(base, lang)
                prel = os.path.relpath(p, root)
                if not os.path.exists(p):
                    problems.append('%s: missing (the translation of %s)' % (prel, rel))
                    continue
                with open(p, encoding='utf-8') as fh:
                    head = [fh.readline().rstrip('\n') for _ in range(5)]
                want = switcher(base, lang)
                if lang == 'en':
                    if want not in head:
                        problems.append('%s: no language line in the first lines; it should read: %s'
                                        % (prel, want))
                elif head[0] != want:
                    problems.append('%s:1: the language line should read: %s' % (prel, want))
                s = scan(p)
                check_links(p, lang, s[2], root, problems)
                if lang == 'en':
                    en = s
                    continue
                if s[0] != en[0]:
                    n = next((i for i, (a, b) in enumerate(zip(s[0], en[0])) if a != b),
                             min(len(s[0]), len(en[0])))
                    problems.append('%s: headings differ from %s from heading %d on (%d here, %d in English)'
                                    % (prel, rel, n + 1, len(s[0]), len(en[0])))
                if s[1] != en[1]:
                    problems.append('%s: %d code blocks, %s has %d' % (prel, s[1], rel, en[1]))
    for p in problems:
        print(p)
    print('checki18n: %d pages x %d languages, %d translation problem%s'
          % (pages, len(LANGS), len(problems), '' if len(problems) == 1 else 's'))
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
