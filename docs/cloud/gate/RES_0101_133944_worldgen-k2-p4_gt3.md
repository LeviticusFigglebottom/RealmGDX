# Result 0101_133944_worldgen-k2-p4_gt3 (part, by GT3)

**GT3 has the whole of this list, on 86f7e759f4. gdx/ is byte for byte that of 2d7792696c, from which this voxel library was built, so it is the library of this sha.**
test_every_people takes `-- only=...`, not `--only=...`; with two dashes it would have run all ten peoples. GT3 runs it with `only=`.

**test_town_every_house, word at 14:24 UTC: NOT ONE SCRIPT ERROR in 41 minutes, the ice's fault is cured.** GT3's machine then ran out of memory and killed it in the second place (GT3's fault, a data check beside it); that place runs again alone (only=b). What it had said by then, RED in two rows:
- EHa2, Draamere (a city of the canopy_kin): two of 58 doors have no card: `The Sign of the Peel (bakery): no card: '[@interact] Trade with Hola Tilu-piko'` and `Haku's School (academy): no card: '[@interact] Trade with Haku Belo-kemo'`. All else in Draamere green.
- EHb1, Yrestead (a town of the fenfolk): one of 43 houses of a trade is dark, a farmstead.

**test_home_place, still running, word at 14:36 UTC: A FILE IS MISSING ON 86f7e759f4.** HomePlace now reads its roles from the theme, `towns/home_roles.json` (const ROLES), and no file of that name is in the commit. So `ThemeData.table(ROLES)` is empty: SCRIPT ERROR `Invalid access to property or key 'kinds' on a base object of type 'Dictionary'` at home_place.gd:92 (HomePlace.town), then the test's own errors for 'places', and **HP2b RED: the basin answers with no places**. On 2d7792696c the suite was green.
