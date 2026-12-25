# Mini SIM contract (datalint test fixture)

## 4.3 Streams

```
0x01 MON 01 Hunt 02 LairGrowth
0x02 QST 01 Callback
0x03 WG  01 Calendar
```

## 6.11 SituationKind

<!-- enum SituationKind -->
```
SituationKind (u8)
0 shortage   1 feud
```

## 6.12 EventKind

<!-- enum EventKind -->
```
EventKind (u16)
0 None
1 Theft
2 Death
3 PolicyEnacted
4 PolicyRepealed
```

**Aliases** `Killed` is written as Death with a cause.

## 10.1 DeedKind

<!-- enum DeedKind -->
```
DeedKind (u16)
0 None
1 Kill
2 Theft
3 Death
```
