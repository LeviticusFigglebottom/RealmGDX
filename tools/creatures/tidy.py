"""Numbers as creature files hold them: at most five decimals, no minus nought.

A longer number (0.16097454545454548) has more digits than one exact step can read back, so two builds of the engine may
read it one last digit apart, print it apart, and call a bake stale that is not (shard_wraith on Linux, 2026-12-22).
test_creatures BAKED refuses such numbers in any creature file."""
import re

PLACES = 5


def tidy(v):
    if isinstance(v, float):
        q = round(v, PLACES)
        return 0.0 if q == 0 else q
    if isinstance(v, dict):
        return {k: tidy(x) for k, x in v.items()}
    if isinstance(v, (list, tuple)):
        return [tidy(x) for x in v]
    return v


LONG = re.compile(r'(?<![\w#".])-?\d+\.\d{%d,}(?:[eE][-+]?\d+)?(?![\w"])' % (PLACES + 1))


def tidy_text(s):
    """The same for a file already written: only its long numbers change."""
    return LONG.sub(lambda m: repr(tidy(float(m.group(0)))), s)
