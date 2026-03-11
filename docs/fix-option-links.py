# nixosOptionsDoc's CommonMark leaves option references as empty links
# (`[](#opt-foo.bar)`) and headings without anchors, expecting the NixOS
# manual renderer to fill them in. Do that for mdBook.
import re
import sys


def unescape(s):
    return re.sub(r"\\(.)", r"\1", s)


def anchor(name):
    return "opt-" + re.sub(r"[^A-Za-z0-9._-]", "_", name)


def heading(m):
    return f"{m.group(0)} {{#{anchor(unescape(m.group(1)))}}}"


def link(m):
    name = unescape(m.group(1))
    return f"[`{name}`](#{anchor(name)})"


text = sys.stdin.read()
text = re.sub(r"^## (.+)$", heading, text, flags=re.M)
text = re.sub(r"\[\]\(\\?#opt-([^)]+)\)", link, text)
sys.stdout.write(text)
