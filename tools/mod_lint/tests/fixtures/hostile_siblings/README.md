Rows that pass every rule of the rule file (an id, the required keys) and still do not look like the rows the
game ships: text inside a nested object where every sibling has a number, a key one row lacked given a kind its
siblings do not use, a row replaced with a list where a number was. Each is refused alone (`siblings_alike`); the
last row, which only adds a key no sibling has, loads.
