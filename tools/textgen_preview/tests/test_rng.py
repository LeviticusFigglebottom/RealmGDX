from tgp.rng import SplitMix64, fnv1a64


def test_splitmix64_reference_value():
    # SplitMix64 seeded with 0: first output is the published reference 0xE220A8397B1DCDAF
    assert SplitMix64(0).next_u64() == 0xE220A8397B1DCDAF


def test_same_seed_same_sequence():
    a = SplitMix64.stream(1, "names", "testfolk")
    b = SplitMix64.stream(1, "names", "testfolk")
    assert [a.next_u64() for _ in range(50)] == [b.next_u64() for _ in range(50)]


def test_streams_are_independent():
    a = SplitMix64.stream(1, "names", "testfolk")
    b = SplitMix64.stream(1, "names", "otherfolk")
    c = SplitMix64.stream(2, "names", "testfolk")
    first = a.next_u64()
    assert first != b.next_u64()
    assert first != c.next_u64()


def test_unit_range_and_weighted_pick():
    r = SplitMix64(7)
    for _ in range(1000):
        u = r.unit()
        assert 0.0 <= u < 1.0
    counts = [0, 0, 0]
    for _ in range(3000):
        counts[r.pick_weighted([1, 0, 3])] += 1
    assert counts[1] == 0  # zero weight never picked
    assert counts[2] > counts[0] * 2
    assert r.pick_weighted([0, 0]) == -1


def test_fnv_is_stable():
    assert fnv1a64("") == 0xCBF29CE484222325
    assert fnv1a64("a") == 0xAF63DC4C8601EC8C
