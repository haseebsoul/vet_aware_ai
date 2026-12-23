# Asset provenance

## Demo pet photos (50 distinct images)

Each sample pet in `lib/data/demo_catalog.dart` (`demo-pet-1` … `demo-pet-50`)
has its own distinct photo: `assets/images/pets/pet_01.jpg` … `pet_50.jpg`,
in pet order. Species distribution: 15 Dog, 15 Cat, 5 Bird, 5 Rabbit,
5 Fish, 5 Reptile; each photo was visually checked to match its species.

Source: Unsplash (Unsplash License, free to use), direct CDN
`https://images.unsplash.com/photo-<id>?auto=format&fit=crop&w=1600&q=80`,
resized locally to max 1200px on the longest side, JPEG quality 80.

| Asset | Pet ID | Species | Source (images.unsplash.com) | Downloaded | Bundled | Bytes | MD5 |
|---|---|---|---|---|---|---:|---|
| `pets/pet_01.jpg` | demo-pet-1 | Dog | photo-1543466835-00a7907e9de1 | 1600x1200 | 1200x900 | 80772 | `f38585ff8d1dd1e8f03d567ff6ac821b` |
| `pets/pet_02.jpg` | demo-pet-2 | Cat | photo-1518791841217-8f162f1e1131 | 1600x1067 | 1200x800 | 129196 | `17450cac7852d751a1c236aae6dbabce` |
| `pets/pet_03.jpg` | demo-pet-3 | Dog | photo-1537151625747-768eb6cf92b2 | 1600x2415 | 795x1200 | 76802 | `fe4c0708ef900af81d82ec32a0c42315` |
| `pets/pet_04.jpg` | demo-pet-4 | Cat | photo-1495360010541-f48722b34f7d | 1600x2133 | 900x1200 | 82862 | `91ac6e4ba822f777b688ff7cf591b990` |
| `pets/pet_05.jpg` | demo-pet-5 | Bird | photo-1452570053594-1b985d6ea890 | 1600x2400 | 800x1200 | 131511 | `8e79324ceae0585b6678d6519286a4b3` |
| `pets/pet_06.jpg` | demo-pet-6 | Rabbit | photo-1591382386627-349b692688ff | 1600x2400 | 800x1200 | 71344 | `1be7a9ec3cac8433ef7c5202fe0499cf` |
| `pets/pet_07.jpg` | demo-pet-7 | Cat | photo-1494256997604-768d1f608cac | 1600x1000 | 1200x750 | 95719 | `8c7b53c6a1726f78f7f78bb278321744` |
| `pets/pet_08.jpg` | demo-pet-8 | Dog | photo-1477884213360-7e9d7dcc1e48 | 1600x1067 | 1200x800 | 77966 | `5230afb233a385db17a015f91723c9e0` |
| `pets/pet_09.jpg` | demo-pet-9 | Fish | photo-1522069169874-c58ec4b76be5 | 1600x2253 | 852x1200 | 27560 | `a002840c9050ca9b9eaaea1a30ac9ded` |
| `pets/pet_10.jpg` | demo-pet-10 | Reptile | photo-1504450874802-0ba2bcd9b5ae | 1600x1600 | 1200x1200 | 320776 | `5e01be589a9eb759d76abf3ffd855e7f` |
| `pets/pet_11.jpg` | demo-pet-11 | Dog | photo-1544568100-847a948585b9 | 1600x1200 | 1200x900 | 105733 | `f459d32cc17cce50328957828d7e17f2` |
| `pets/pet_12.jpg` | demo-pet-12 | Cat | photo-1574158622682-e40e69881006 | 1600x1600 | 1200x1200 | 173535 | `945076a724630b62f97020a51ea4d184` |
| `pets/pet_13.jpg` | demo-pet-13 | Dog | photo-1583511655857-d19b40a7a54e | 1600x1069 | 1200x802 | 56547 | `ec6afa5d2634afeff71970517db3e8b6` |
| `pets/pet_14.jpg` | demo-pet-14 | Cat | photo-1596854407944-bf87f6fdd49e | 1600x1600 | 1200x1200 | 124499 | `d2916c323ce1874f45628a58eb5c41a5` |
| `pets/pet_15.jpg` | demo-pet-15 | Bird | photo-1555169062-013468b47731 | 1600x2400 | 800x1200 | 42351 | `27d3b775196bb6c4ded68915b46901a7` |
| `pets/pet_16.jpg` | demo-pet-16 | Rabbit | photo-1452857297128-d9c29adba80b | 1600x1200 | 1200x900 | 120942 | `4be3d93e5ac3a88f5df94a56aae1cb54` |
| `pets/pet_17.jpg` | demo-pet-17 | Cat | photo-1548247416-ec66f4900b2e | 1600x2210 | 869x1200 | 105214 | `8857b180af954078a7b71994bdc3de8c` |
| `pets/pet_18.jpg` | demo-pet-18 | Dog | photo-1530281700549-e82e7bf110d6 | 1600x2397 | 801x1200 | 101219 | `9b8a2512d5eb500b6a021f4c4a93b5d9` |
| `pets/pet_19.jpg` | demo-pet-19 | Fish | photo-1535591273668-578e31182c4f | 1600x1067 | 1200x800 | 82963 | `8bf3a11e7ddf6292b32edb66749f08f8` |
| `pets/pet_20.jpg` | demo-pet-20 | Reptile | photo-1437622368342-7a3d73a34c8f | 1600x1000 | 1200x750 | 80557 | `4833f5d70f74069c75a1ba96e97947fd` |
| `pets/pet_21.jpg` | demo-pet-21 | Dog | photo-1561037404-61cd46aa615b | 1600x1067 | 1200x800 | 53797 | `a582454e36ea269274840dfa56d22f89` |
| `pets/pet_22.jpg` | demo-pet-22 | Cat | photo-1529778873920-4da4926a72c2 | 1600x2133 | 900x1200 | 139333 | `bbb647dc0fbee0b08690955a3096f527` |
| `pets/pet_23.jpg` | demo-pet-23 | Dog | photo-1518717758536-85ae29035b6d | 1600x1067 | 1200x800 | 105659 | `6e55403970eeeb0a38a1901a9be5e9d2` |
| `pets/pet_24.jpg` | demo-pet-24 | Cat | photo-1511044568932-338cba0ad803 | 1600x1067 | 1200x800 | 152646 | `909bc0eb8da69357d428de5a520472a0` |
| `pets/pet_25.jpg` | demo-pet-25 | Bird | photo-1522858547137-f1dcec554f55 | 1600x1067 | 1200x800 | 65839 | `3e832cec74a09aaaada0fed378b40663` |
| `pets/pet_26.jpg` | demo-pet-26 | Rabbit | photo-1535241749838-299277b6305f | 1600x2083 | 922x1200 | 127797 | `a5722eb9cc62eb5649e65f4eef472b83` |
| `pets/pet_27.jpg` | demo-pet-27 | Cat | photo-1491485880348-85d48a9e5312 | 1600x1067 | 1200x800 | 98091 | `53ce3842b1b473fcce0afb812151bcbe` |
| `pets/pet_28.jpg` | demo-pet-28 | Dog | photo-1587300003388-59208cc962cb | 1600x1067 | 1200x800 | 75923 | `12205398d7178da106f72558ef143832` |
| `pets/pet_29.jpg` | demo-pet-29 | Fish | photo-1524704654690-b56c05c78a00 | 1600x1068 | 1200x801 | 36414 | `002f65a24938cf5b7300edd2daee94bc` |
| `pets/pet_30.jpg` | demo-pet-30 | Reptile | photo-1518467166778-b88f373ffec7 | 1600x900 | 1200x675 | 80036 | `9cbce9436dc5b99032710d127f2d18e1` |
| `pets/pet_31.jpg` | demo-pet-31 | Dog | photo-1591160690555-5debfba289f0 | 1600x2000 | 960x1200 | 104245 | `1eb832406ffe6d15a64d0795e0208277` |
| `pets/pet_32.jpg` | demo-pet-32 | Cat | photo-1513360371669-4adf3dd7dff8 | 1600x1067 | 1200x800 | 70976 | `b33b1a9ee2230524bcb44f06b9af7891` |
| `pets/pet_33.jpg` | demo-pet-33 | Dog | photo-1558788353-f76d92427f16 | 1600x2120 | 906x1200 | 98071 | `14bc2002c2d7d44f205b011c3b071fad` |
| `pets/pet_34.jpg` | demo-pet-34 | Cat | photo-1526336024174-e58f5cdd8e13 | 1600x2400 | 800x1200 | 90489 | `e3406b4f5e3675183b8af792e1160998` |
| `pets/pet_35.jpg` | demo-pet-35 | Bird | photo-1544923408-75c5cef46f14 | 1600x2000 | 960x1200 | 173729 | `681a1dea1b4d578aeb3fd893307330fe` |
| `pets/pet_36.jpg` | demo-pet-36 | Rabbit | photo-1583301286816-f4f05e1e8b25 | 1600x1200 | 1200x900 | 252710 | `b01f8b6d3fc5d355594682e3a0c67f14` |
| `pets/pet_37.jpg` | demo-pet-37 | Cat | photo-1543852786-1cf6624b9987 | 1600x2400 | 800x1200 | 131050 | `8e706e604122dbd7a82c73d1f92b74cc` |
| `pets/pet_38.jpg` | demo-pet-38 | Dog | photo-1568572933382-74d440642117 | 1600x2133 | 900x1200 | 100092 | `4d639d63c9f4fde074a00140c32754fd` |
| `pets/pet_39.jpg` | demo-pet-39 | Fish | photo-1544552866-d3ed42536cfd | 1600x1067 | 1200x800 | 105511 | `0786b5809395fb1d8926fc40b2de5b7a` |
| `pets/pet_40.jpg` | demo-pet-40 | Reptile | photo-1555358313-d971e6f5c130 | 1600x1067 | 1200x800 | 85654 | `033e4947cfb4e22d37197edf81d82046` |
| `pets/pet_41.jpg` | demo-pet-41 | Dog | photo-1596492784531-6e6eb5ea9993 | 1600x2400 | 800x1200 | 115040 | `1f6967c389cf8cb9c528de33fd64adf2` |
| `pets/pet_42.jpg` | demo-pet-42 | Cat | photo-1516750105099-4b8a83e217ee | 1600x1067 | 1200x800 | 98110 | `3a113a45ae6afe6c34812259dc370ae4` |
| `pets/pet_43.jpg` | demo-pet-43 | Dog | photo-1560807707-8cc77767d783 | 1600x2135 | 899x1200 | 59394 | `4115fed13727aca3149296a2c3f01bc6` |
| `pets/pet_44.jpg` | demo-pet-44 | Cat | photo-1536590158209-e9d615d525e4 | 1600x2400 | 800x1200 | 61705 | `7dde1841e918d7ab5b11578f08433bb9` |
| `pets/pet_45.jpg` | demo-pet-45 | Bird | photo-1550853024-fae8cd4be47f | 1600x1579 | 1200x1184 | 127354 | `7b9cd23ac57f00f222c0e87c8b6013b1` |
| `pets/pet_46.jpg` | demo-pet-46 | Rabbit | photo-1480554840075-72cbdabbf689 | 1600x1067 | 1200x800 | 81543 | `d8bc65d3732e2ae97355bfd26510f976` |
| `pets/pet_47.jpg` | demo-pet-47 | Cat | photo-1519052537078-e6302a4968d4 | 1600x1067 | 1200x800 | 81669 | `9e5e7a0006e0cff969359961bd92db45` |
| `pets/pet_48.jpg` | demo-pet-48 | Dog | photo-1534361960057-19889db9621e | 1600x1067 | 1200x800 | 95812 | `d3fddc60e3848c811598817dc9401466` |
| `pets/pet_49.jpg` | demo-pet-49 | Fish | photo-1534043464124-3be32fe000c9 | 1600x2286 | 840x1200 | 84756 | `2b33d5157f3cd7fe46ff2cb5f4c01c8d` |
| `pets/pet_50.jpg` | demo-pet-50 | Reptile | photo-1612049094164-9f016e7a449d | 1600x2000 | 960x1200 | 98822 | `b882a92c11f24ba1b72fedef70b73737` |

All 50 bundled MD5 hashes are unique, and none matches any pre-existing
asset in `assets/images/` (verified by `tool/verify_assets.py`).

## pet_hero.jpg fix

`assets/images/pet_hero.jpg` was byte-identical to
`assets/images/tip_exercise.jpg` (MD5 `aed56d2de844c78ac33401cfd66358af`,
Unsplash photo-1548199973-03cce0bbc87b). All 11 references
(welcome, landing, home, preset pet images, and 7 in the demo catalogue)
now point at the existing `assets/images/tip_exercise.jpg` — same image,
no visual change — and the duplicate `pet_hero.jpg` file was removed.
There is no `pet_care_hero.png` in this repo; `tip_exercise.jpg` is the
actual existing asset for that photo.

## Remaining duplicate hashes in assets/images/ (pre-existing, intentional names)

- `kitten.jpg` = `pet_login.jpg` (photo-1592194996308-7b43878e84a6)
- `rabbit.jpg` = `pet_signup.jpg` (photo-1585110396000-c9ffd4e4b308)

These pairs keep screen-specific names (login/signup) versus preset-pet
names; they were left untouched. No other duplicates exist among
`assets/images/` + `assets/images/pets/` (see verify script output).

Other bundled photos are credited in `assets/images/CREDITS.md`.
