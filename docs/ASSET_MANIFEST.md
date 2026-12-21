# Asset Manifest

Generated: **2026-12-21** · Git HEAD at generation: `0528a480ef83a0a9040adab922227ba3eec6049a` · Branch: `repair/complete-fix`

## Scope and method

- "Tracked" = listed by `git ls-files` in this repo at generation time. Binary asset = tracked file with one of these extensions: `.ico`, `.jpg`, `.png`, `.ttf`, `.wav` (the only binary-asset extensions present among tracked files).
- This intentionally includes **all** tracked binary files, not only bundled app assets: platform icons/launch images, `docs/ui-review/` screenshots and `test/failures/` images are listed in their own sections so nothing tracked is omitted.
- SHA-256 and size are computed from the working-tree file bytes. Dimensions are pixel width×height read with Python PIL (Pillow 10.2.0) for raster images; `—` for fonts/sounds.
- Perceptual hash = 64-bit **average hash (aHash)**: PIL `convert("L")`, resize to 8×8 with `LANCZOS`, bit = 1 where pixel > mean, rendered as 16 hex digits. It is given for every bundled image under `assets/images/` (the 50 pet images in `assets/images/pets/` plus the 19 other bundled images), and `—` elsewhere.
- Regenerate after adding/removing/replacing any binary file; do not hand-edit hashes.

## Summary

- **213 tracked binary files**, 17,276,950 bytes total.
- By extension: `.ico` × 1, `.jpg` × 68, `.png` × 122, `.ttf` × 5, `.wav` × 17.

| Category | Files | Bytes |
|---|---:|---:|
| Bundled pet images (`assets/images/pets/`) | 50 | 5,140,335 |
| Other bundled images (`assets/images/`) | 19 | 1,817,128 |
| Bundled fonts (`assets/fonts/`) | 5 | 182,360 |
| Bundled sounds (`assets/sounds/`) | 17 | 468,208 |
| Platform icons and launch images (Android/iOS/macOS/web/Windows) | 36 | 395,534 |
| Documentation UI-review images (`docs/ui-review/`) | 54 | 5,950,547 |
| Test failure images (`test/failures/`) | 32 | 3,322,838 |
| **Total** | **213** | **17,276,950** |

## Duplicate detection

### Exact duplicates (identical SHA-256): 32 groups, 67 files, 35 redundant copies (3,317,195 bytes)

Most groups are expected copies (before/current UI screenshots, golden-test `*_testImage.png` vs the `after/` screenshot, same-pixel-size platform icons, regular vs maskable web icons, identical iOS launch placeholders). The three groups touching bundled app images are listed first: two of them (`kitten.jpg`=`pet_login.jpg`, `pet_signup.jpg`=`rabbit.jpg`) mean two bundled names serve the identical photo, and the third is the app icon also stored as the iOS 1024 icon and the icon-candidate final.

- `ad153be43e67b2ac3ba1a9a51636648c5f4e773ae53992b2d041e4f001300a98` (40,648 bytes each): `assets/images/app_icon.png`, `docs/ui-review/icon-candidates/final-icon-1024.png`, `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png`
- `4494fc18cacca444803228c2740fa60bcbed6bcda7f96ec8066552c68aa52f4b` (65,113 bytes each): `assets/images/kitten.jpg`, `assets/images/pet_login.jpg`
- `c702b357973433d40397bad89e3af5f4a3164ddd243f654a5b0a422d13caad38` (128,103 bytes each): `assets/images/pet_signup.jpg`, `assets/images/rabbit.jpg`
- `d12fd87edf313305c681d5e86d2da9e03e7a01912a5bb44686ec5440376064ee` (9,664 bytes each): `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`, `web/icons/Icon-192.png`, `web/icons/Icon-maskable-192.png`
- `d5004bac949ae439c3fae95145cbd01886c3942005e29a411effef59a736d3db` (70,933 bytes each): `docs/ui-review/after/discover.png`, `test/failures/discover_testImage.png`
- `15b5bf0789446c20070ac423664cb43112baa99b940022b0461bf0a2ecb87f5f` (41,670 bytes each): `docs/ui-review/after/doctor_dashboard.png`, `test/failures/doctor_dashboard_testImage.png`
- `7854e0d3f5ad4bf269926d7a3ad1866e894ac2b22db875ec812fb9dde8635655` (144,187 bytes each): `docs/ui-review/after/doctors.png`, `test/failures/doctors_testImage.png`
- `113a28a63d65a0bfc366f244dc6e2e4087b0bbb067e2356653444ed701bcf4a2` (106,516 bytes each): `docs/ui-review/after/health.png`, `test/failures/health_testImage.png`
- `84a733f0364a700db155adc26ea8b8c9e855cc04aebfdb2363b775c4abab69ff` (37,662 bytes each): `docs/ui-review/after/home.png`, `test/failures/home_testImage.png`
- `452399e44e46b18016b9831e552550664ef7d1005c867ba6fdfe386ab04af3a2` (36,929 bytes each): `docs/ui-review/after/my_pets.png`, `test/failures/my_pets_testImage.png`
- `67f1051daaaad38ed2aa580b137106b0b521101d7f0d33e88561ee7dd22608fa` (58,870 bytes each): `docs/ui-review/after/profile.png`, `test/failures/profile_testImage.png`
- `d3a61fa0ce9d651e3ab1ccfaba58654c3a39239600d8356ef0e8054bde71af19` (66,453 bytes each): `docs/ui-review/after/store.png`, `test/failures/store_testImage.png`
- `540382473d072c9fd518f920be2505f479caa637d6ef9781bd9473d65b65f180` (104,054 bytes each): `docs/ui-review/before/add_pet.png`, `docs/ui-review/current/add_pet.png`
- `6a7263f8b24d1870ecc886d7758315040924f65f91a8e2165c6396cdb4f8da53` (259,331 bytes each): `docs/ui-review/before/article.png`, `docs/ui-review/current/article.png`
- `b0b3f4a9cc72c446461cef8292a367576d71c3343cac6fd773f7da393135ae18` (265,228 bytes each): `docs/ui-review/before/doctor_detail.png`, `docs/ui-review/current/doctor_detail.png`
- `036eaa4474a9b6b6511dcbcde7cd0065bc178e82f2509ab3238eb400e8c47523` (167,778 bytes each): `docs/ui-review/before/doctors.png`, `docs/ui-review/current/doctors.png`
- `e58217f05934cb271f1c861aee80761fb51d7a0e8d6df8cd0801ca1ae81e5d36` (82,171 bytes each): `docs/ui-review/before/health_check.png`, `docs/ui-review/current/health_check.png`
- `85a8e129c019ed17722989fb166a5158b72c546bbed6dfacbfdcdc7c54d6b528` (169,910 bytes each): `docs/ui-review/before/home.png`, `docs/ui-review/current/home.png`
- `69dd112053962d235bf5c5b664f93ab84c440577b5c7624911b9e992c55db333` (161,340 bytes each): `docs/ui-review/before/home_375.png`, `docs/ui-review/current/home_375.png`
- `d9c4d14ca5c8293eff618afb30ce18d73fca9bd6373c9a9112b5a835293880e5` (185,265 bytes each): `docs/ui-review/before/home_430.png`, `docs/ui-review/current/home_430.png`
- `6b176a187bf14046e270ad5c90d16a45e8d84372043d8b5952b85806e3cc0fb6` (487,046 bytes each): `docs/ui-review/before/home_834.png`, `docs/ui-review/current/home_834.png`
- `7864edf283f6627ccd164d3b123b80f3ed0b53e367153ad95ba427887b897b10` (42,830 bytes each): `docs/ui-review/before/learn.png`, `docs/ui-review/current/learn.png`
- `8127df4478051733f6fc038ba1063389b76b1fec61a6a062b15de757325a2c88` (24,370 bytes each): `docs/ui-review/before/login.png`, `docs/ui-review/current/login.png`
- `d418026c1a72de78986fddfe665c9a45e6b8c6a84b50b825c6d4f60754a519ed` (171,005 bytes each): `docs/ui-review/before/my_pets.png`, `docs/ui-review/current/my_pets.png`
- `d2fd39c417d4385338a60c7a6cdc0333c8d535a832ace7ae4a550f49811e4cfa` (165,983 bytes each): `docs/ui-review/before/pet_detail.png`, `docs/ui-review/current/pet_detail.png`
- `5edf22dc9592cdfcabadc96136bc329995b6e4aec56aa3d2c9c45582def01172` (57,409 bytes each): `docs/ui-review/before/profile.png`, `docs/ui-review/current/profile.png`
- `c89a2cb054197606110bfb283876c432d3848497c32b6b3bd0d7fa745ba21aa4` (37,182 bytes each): `docs/ui-review/before/signup.png`, `docs/ui-review/current/signup.png`
- `540b2f7729f6fa2ee37c1e30fb4c6ec08bd19c52972c408502ec7136d1ec4d61` (47,140 bytes each): `docs/ui-review/before/welcome.png`, `docs/ui-review/current/welcome.png`
- `fca00fe711ec24e4073262d2e49e16eceb8736c9e3e383f686d29a55ad5ff791` (1,923 bytes each): `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png`, `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png`
- `bea38d2022b7f7159849e2073cf8c0e4fbe0317cbe9da1e32e14cf5ca251df2b` (6,136 bytes each): `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png`, `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png`
- `93ae7d494fad0fb30cbf3ae746a39c4bc7a0f8bbf87fbb587a3f3c01f3c5ce20` (68 bytes each): `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png`, `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png`, `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png`
- `ea751706c2051b27020936f97f3ba8db4e0c48360b641abea0ac55caa9d0ecf5` (23,898 bytes each): `web/icons/Icon-512.png`, `web/icons/Icon-maskable-512.png`

### Pet-image near-duplicates (aHash Hamming distance, `assets/images/pets/pet_01.jpg`–`pet_50.jpg`)

- 50 pet images, **50 distinct aHashes and 50 distinct SHA-256s** — no exact or aHash-identical duplicate among `pet_01`–`pet_50`.
- Closest pair distance: **6/64** (`assets/images/pets/pet_38.jpg` vs `assets/images/pets/pet_44.jpg`) — similar composition, not a duplicate. Pairs at distance ≤ 10/64 (7):

| Hamming distance (/64) | Image A | Image B |
|---:|---|---|
| 6 | `assets/images/pets/pet_38.jpg` | `assets/images/pets/pet_44.jpg` |
| 8 | `assets/images/pets/pet_09.jpg` | `assets/images/pets/pet_29.jpg` |
| 9 | `assets/images/pets/pet_13.jpg` | `assets/images/pets/pet_49.jpg` |
| 10 | `assets/images/pets/pet_15.jpg` | `assets/images/pets/pet_29.jpg` |
| 10 | `assets/images/pets/pet_19.jpg` | `assets/images/pets/pet_30.jpg` |
| 10 | `assets/images/pets/pet_19.jpg` | `assets/images/pets/pet_50.jpg` |
| 10 | `assets/images/pets/pet_30.jpg` | `assets/images/pets/pet_50.jpg` |

- Across all 69 bundled images (`assets/images/**`), aHash-identical pairs: 2 — `assets/images/kitten.jpg` = `assets/images/pet_login.jpg`; `assets/images/pet_signup.jpg` = `assets/images/rabbit.jpg` (these are also the exact SHA-256 duplicates above).

## Full manifest

### Bundled pet images (`assets/images/pets/`) — 50 files

| Path | Size (bytes) | Dimensions (px) | SHA-256 | aHash (8×8) |
|---|---:|---|---|---|
| `assets/images/pets/pet_01.jpg` | 80,772 | 1200×900 | `33fa2d3207a3425675acc8fc14081f1cd7181bdebe55f84cf309e65ab11ba62b` | `00386d6bc3c7ffe7` |
| `assets/images/pets/pet_02.jpg` | 129,196 | 1200×800 | `481e8f2f52504d6a6f5ab346959e386aa5212e25ee5c4ee6ffd687aeab6e4118` | `fdcdcfc7a3c1c0ff` |
| `assets/images/pets/pet_03.jpg` | 76,802 | 795×1200 | `0a50a0a0e7baff881d925052a7d0d1b276c8f2094b12fa6e73a2e6520d68da74` | `1e70980230382c28` |
| `assets/images/pets/pet_04.jpg` | 82,862 | 900×1200 | `43a150bdca6742b5a6d9f6c557abbaded6cc9f727f4e065572739791aa465eb8` | `ffff8f0747c1017f` |
| `assets/images/pets/pet_05.jpg` | 131,511 | 800×1200 | `d1ea68fa2661c814fe4442f217dd2285c7932872d5736158d990c40da1065500` | `071f076367c76060` |
| `assets/images/pets/pet_06.jpg` | 71,344 | 800×1200 | `6aa05b26814a8cf435aa6b675c522d627f6c9533cef65aec2768eab7512dec40` | `0000183cfcffffff` |
| `assets/images/pets/pet_07.jpg` | 95,719 | 1200×750 | `3b7a46940de344aadb415825cfdc976b536b400e11a2b0b33d308d669828bdc6` | `3038010181e0feff` |
| `assets/images/pets/pet_08.jpg` | 77,966 | 1200×800 | `3a15814e6d4ce35b302a969140a16b712d6f1ec49ae0765d7fc48f51fe0f334c` | `0c0c080c1a1a3a7b` |
| `assets/images/pets/pet_09.jpg` | 27,560 | 852×1200 | `346b5ad4acead080e18cb6e3cdaf8503dc9bcb531c613efc5fd4bc7d0576a0b8` | `00001c1c3c200000` |
| `assets/images/pets/pet_10.jpg` | 320,776 | 1200×1200 | `fec172cecca04702c557833d3afe6c0dacfe42c87773d91facf27f45928b9e0e` | `ffdfcfe3e0c0c080` |
| `assets/images/pets/pet_11.jpg` | 105,733 | 1200×900 | `25d59360439e4a981ab3add36331fb7b4b0822e4f8b85d5011085d10e52b7ea8` | `1e1e1e18187a3b10` |
| `assets/images/pets/pet_12.jpg` | 173,535 | 1200×1200 | `47e2f865bb83ecdbe8ec435f644952cad2b69ab4b14a3e45cab33f6aa1bb95ba` | `0010303e9e9f878f` |
| `assets/images/pets/pet_13.jpg` | 56,547 | 1200×802 | `c63d38a0475e0f783b6d185b764344402d10b7f2bac5df27bcfb05f36048d969` | `387c7e7e7e382000` |
| `assets/images/pets/pet_14.jpg` | 124,499 | 1200×1200 | `4fa7ed240d7d9605d6cfbc2249707e3d15501fdf08e10a18bef0e365369131d2` | `fffbd9c1e1c0c0ff` |
| `assets/images/pets/pet_15.jpg` | 42,351 | 800×1200 | `bd6667fcd44afb1b3099101ea3f290f71675252d8e6f5a3b8ba0e13c53f5ad48` | `001818fff0100000` |
| `assets/images/pets/pet_16.jpg` | 120,942 | 1200×900 | `a9332700da21c2784390ea0e61a208bc05981e1818ef051834ceeff60ea0ec71` | `7ffffff68c084800` |
| `assets/images/pets/pet_17.jpg` | 105,214 | 869×1200 | `80eb9ae9e0daf07b44d3fdd45c8a2bb138c98b150b533f63a9a73701cd0a970e` | `7e7e320000e0e0fd` |
| `assets/images/pets/pet_18.jpg` | 101,219 | 801×1200 | `91b35785df32450fe6ac59d0c8577f756d1eda42f4298ba0a9c14a4b3cf7d618` | `ffffffc60003e2c0` |
| `assets/images/pets/pet_19.jpg` | 82,963 | 1200×800 | `0b5f7d320c9b632eb19a7ef612e721895c5575555f9a49d0e8818042a4c6be02` | `fcf0f9fcf8000010` |
| `assets/images/pets/pet_20.jpg` | 80,557 | 1200×750 | `57b28628cced9afe6f31c0385c5df4b1f07dff9622bb76c4e7ac278c817a3ca4` | `600c3e7c7cc00000` |
| `assets/images/pets/pet_21.jpg` | 53,797 | 1200×800 | `86bdfad620dfd4c018fe170ecba332824846a2c31020607326e1ccfd9349d384` | `ffe1e1e1e3f3f7f7` |
| `assets/images/pets/pet_22.jpg` | 139,333 | 900×1200 | `62d92a8d011587804dbf89f33b9265a578a9b3a4d2129cd2d29c59a778410bc1` | `0000c4c7e7e3c3ff` |
| `assets/images/pets/pet_23.jpg` | 105,659 | 1200×800 | `bed9214e309fd129b85200873692c18e2e3c272244827a1accd989922c37094d` | `7e275bdbe7e1e060` |
| `assets/images/pets/pet_24.jpg` | 152,646 | 1200×800 | `122a47fdc7d096c109874c716a3ffa2306302de322ebe08810887353ac4393b1` | `70f8e4fce78381db` |
| `assets/images/pets/pet_25.jpg` | 65,839 | 1200×800 | `4ab3c386fb45aee7d3d51caea1d8863be2f2e5ad5aa270315ef4d272825299b0` | `73f1f0f0f0f8fc1c` |
| `assets/images/pets/pet_26.jpg` | 127,797 | 922×1200 | `2b217a60902180ec6f1ae8ca2fb7fa26132aad1e27caf2e647a4826aa57ecab5` | `8f9f5e7efe1c0000` |
| `assets/images/pets/pet_27.jpg` | 98,091 | 1200×800 | `eb6b1c9a260481f66b4d73934749b0bd49d96c39993d5d3d44a898800524a8ce` | `664c5c4e416038fd` |
| `assets/images/pets/pet_28.jpg` | 75,923 | 1200×800 | `ce0c9dd7102b18cd30cd46298d6a4e8160dc43fca8d0ae25814f4741d6755108` | `fffbe321121878f8` |
| `assets/images/pets/pet_29.jpg` | 36,414 | 1200×801 | `651153abc71ce9f588485e04864a307c98bdd0719c95fe9eea9e21c9214c863a` | `001078fc3c000000` |
| `assets/images/pets/pet_30.jpg` | 80,036 | 1200×675 | `566b6979bed7b57d72cee92e5079bf9d9a8d1f66fdfbdcdc303f7f471684ea33` | `f0f0f8f4f4980000` |
| `assets/images/pets/pet_31.jpg` | 104,245 | 960×1200 | `f4418c98bdb6ebb12ac17e3f4d59da18f4b50b5383221b135dc3988604443055` | `ffffc4044446c3f7` |
| `assets/images/pets/pet_32.jpg` | 70,976 | 1200×800 | `7e02f732a0265da619e8a1f565455e74f51e641d493b4337cdcd12ac6b2aae6c` | `3b3c3e76860c6828` |
| `assets/images/pets/pet_33.jpg` | 98,071 | 906×1200 | `33cfa231b2379d4564c60832361eb5aa15bc278a5445945215bf186f0244e6b5` | `c0fcdece0e030707` |
| `assets/images/pets/pet_34.jpg` | 90,489 | 800×1200 | `57cabdcff38d33f409ca38568b8e6f6979c11030549c650772ce32d4af9aba02` | `000060733f3f7f7c` |
| `assets/images/pets/pet_35.jpg` | 173,729 | 960×1200 | `3eda6402d144692ecd86de7908e7a1df89866751310496f6c763b1a29e8d5b4d` | `f0f0d88e9403c0f0` |
| `assets/images/pets/pet_36.jpg` | 252,710 | 1200×900 | `967e4c4f03109557257f689189d021cd720e8caf5adcf18a7548af904333d5be` | `ffffbf0e0e0080fc` |
| `assets/images/pets/pet_37.jpg` | 131,050 | 800×1200 | `deec8588d49926958c1401c10c7497111afcb1da5c38ccb6cfcdbd5c61068021` | `ff9767223270f0f0` |
| `assets/images/pets/pet_38.jpg` | 100,092 | 900×1200 | `a4f42c13c51e4a7a2c5dbf48d7ebf1c28923335a220d35bb84df41b4e25356f9` | `0000242c3c3c7c7c` |
| `assets/images/pets/pet_39.jpg` | 105,511 | 1200×800 | `b9a060b06d1b488e4d5dc29591f56252860933770ac1ed9a85e7745daa36c966` | `e0c012b3d3f2f4fe` |
| `assets/images/pets/pet_40.jpg` | 85,654 | 1200×800 | `3af5bfb8adb6091cabf46566fb34908924471b9968db7711eb991dcf3f38947c` | `7878fcfe1794e4c0` |
| `assets/images/pets/pet_41.jpg` | 115,040 | 800×1200 | `bb08bf68362c028d5f4a06a87479c98a23c37d45f17c5cfaa104076d41da6c5e` | `fffff3773e400000` |
| `assets/images/pets/pet_42.jpg` | 98,110 | 1200×800 | `d4a706f48b8f74dce45a98a6f9d705742c71e626a0fa597c846b4041330d1e39` | `dfffcce080048fff` |
| `assets/images/pets/pet_43.jpg` | 59,394 | 899×1200 | `49cf618f46443b341cfb4ff64a1aaf4b4e098a6b9f974c41cea7b933f196710d` | `ffffffff000000ff` |
| `assets/images/pets/pet_44.jpg` | 61,705 | 800×1200 | `09ac85bef64bceafe69aa6fdb82c293ace5ca186ed4d884f063587469390dd18` | `0000203c7c7c7c1c` |
| `assets/images/pets/pet_45.jpg` | 127,354 | 1200×1184 | `8e0198bfd5e4346438c3f080c759cd888b57fe2f495db03abb1fbd77e26cc6ab` | `f0ffdf057170c000` |
| `assets/images/pets/pet_46.jpg` | 81,543 | 1200×800 | `970f8b4ba92d5784511a79b2e8fbec9a9ddefae54ed6eb5ccc5f9add7a7c025b` | `4c7c3e1f07070f0f` |
| `assets/images/pets/pet_47.jpg` | 81,669 | 1200×800 | `50131d7bcfbc1d584a8512e866191266fe3a958d506f3cbf0f34720e74b30a7b` | `ffff6c7c7c1c0400` |
| `assets/images/pets/pet_48.jpg` | 95,812 | 1200×800 | `a56e5e51b5c1e98930005678a360adcd5daa64e5211a84a807346c2ac511c6a4` | `00040c0c0efefffc` |
| `assets/images/pets/pet_49.jpg` | 84,756 | 840×1200 | `f709ed983c0757b0d59c22b9d9cdbba9b0ee380ae1bc7650521c8b0c48c28b12` | `00607c7e7e3c0000` |
| `assets/images/pets/pet_50.jpg` | 98,822 | 960×1200 | `1a71975c3777054eae835dec41c10639843e5377051ebee8f474b70fb6650343` | `f8f8f8f8e1c00000` |

### Other bundled images (`assets/images/`) — 19 files

| Path | Size (bytes) | Dimensions (px) | SHA-256 | aHash (8×8) |
|---|---:|---|---|---|
| `assets/images/app_icon.png` | 40,648 | 1024×1024 | `ad153be43e67b2ac3ba1a9a51636648c5f4e773ae53992b2d041e4f001300a98` | `00386c18383e0702` |
| `assets/images/bella_dog.jpg` | 116,917 | 900×1200 | `305dc28b654c164d772d7ac0850a10b338a0203dd48a0507832f8bcf048941c2` | `ffffff83c1c1c3cc` |
| `assets/images/coco_parrot.jpg` | 137,078 | 879×1200 | `642e57b408bcfdc5f3482b8b0102464ddd0c2c3c306e430a013e758545f56f9e` | `707ddede0e0e0080` |
| `assets/images/doc1.jpg` | 103,680 | 1000×667 | `8074434d9890ed7cc7aa622ce51c1e356d09ff42a3450fd335e453f9f34781e4` | `0001093b3b3f3f3f` |
| `assets/images/doc2.jpg` | 52,122 | 1000×667 | `fbf12a5e2a81380ef2631d20558a76185b597fbac08234d92b6812e826b805b4` | `042667676777764e` |
| `assets/images/doc3.jpg` | 50,007 | 667×1000 | `dd3828a1c5cad980613858cb0e1a1ed4f0ba4942f15ac863a64514e0928720c3` | `ffc7838383c3c3c3` |
| `assets/images/doc4.jpg` | 68,421 | 800×1000 | `b654341d8793e8b87a764b7f286ae60eb02e04a3ae8dd5e6395ab3023e22a32b` | `ffe3e7e3c1818181` |
| `assets/images/doc6.jpg` | 66,220 | 667×1000 | `25bf5f9785cde5f674a28c1d026f784b173ab5021ec619b0bc0c50d729b13b42` | `ff77c0000066ffff` |
| `assets/images/ginger_cat.jpg` | 134,208 | 857×1200 | `5210659d51c983d4f4ca364e019f91a8884bae47b0bbf538c42184ca4b6a7d32` | `fffff0b835742400` |
| `assets/images/kitten.jpg` | 65,113 | 800×1200 | `4494fc18cacca444803228c2740fa60bcbed6bcda7f96ec8066552c68aa52f4b` | `fffff3ebcb470002` |
| `assets/images/luna_cat.jpg` | 72,497 | 1200×826 | `f8ca9542567bc9cd5b0fb352398b053ae3204963022cdb3db2535264e43898b2` | `7e47434f5f3f3600` |
| `assets/images/max_dog.jpg` | 118,831 | 749×1200 | `9fe0527c15f759e5108f03c11721e825e17eece8fa3ab9acd46cf6aff2022769` | `6f071c1818f7e7df` |
| `assets/images/pet_login.jpg` | 65,113 | 800×1200 | `4494fc18cacca444803228c2740fa60bcbed6bcda7f96ec8066552c68aa52f4b` | `fffff3ebcb470002` |
| `assets/images/pet_signup.jpg` | 128,103 | 800×1200 | `c702b357973433d40397bad89e3af5f4a3164ddd243f654a5b0a422d13caad38` | `03021c3c3e1e0cff` |
| `assets/images/rabbit.jpg` | 128,103 | 800×1200 | `c702b357973433d40397bad89e3af5f4a3164ddd243f654a5b0a422d13caad38` | `03021c3c3e1e0cff` |
| `assets/images/tip_exercise.jpg` | 90,224 | 1200×801 | `cb94fd683a7e4e3643790e93044ea1f7b4cf03a19ab3ecb38aedc9d322cc9a93` | `ff7c0002333bdb59` |
| `assets/images/tip_feeding.jpg` | 166,882 | 1200×800 | `cc1b84f06af497ae2e39bcfc9a436c19e3dc760bf7e4512b35acdd4fb627fac8` | `3f1723e3e3f7e9b2` |
| `assets/images/tip_grooming.jpg` | 79,934 | 1200×800 | `a48cdeed8f9e3f9f3e94148f05df07ceeadaf791aa04d9766ee0ea948e291de8` | `fbfbf1f3e3e2c040` |
| `assets/images/tip_vaccine.jpg` | 133,027 | 1200×800 | `6aa98cdc9d48f22b3b936f46fd7cf607cb1880645e36c0325a6a427ac64587a0` | `3b3bb3f3e3c14060` |

### Bundled fonts (`assets/fonts/`) — 5 files

| Path | Size (bytes) | Dimensions (px) | SHA-256 | aHash (8×8) |
|---|---:|---|---|---|
| `assets/fonts/Manrope-Bold.ttf` | 36,368 | — | `56d62da3a06bedae1651058bb06954f2e78e7380ea0cb8524aae666dd89afa44` | — |
| `assets/fonts/Manrope-ExtraBold.ttf` | 36,572 | — | `c83f2ab167b500fc2fca3bb5b632d5d4fd24f686e33c7ee0a5e9affdb3770b16` | — |
| `assets/fonts/Manrope-Medium.ttf` | 36,496 | — | `91dabc703a5a7121757fd10f777b9ed55b1efdf01abbffb26d45fc19e53b1617` | — |
| `assets/fonts/Manrope-Regular.ttf` | 36,440 | — | `15084d2e52daf3041ea9efbe9d50b08baf70b7ac694a695f7e792953282e5a57` | — |
| `assets/fonts/Manrope-SemiBold.ttf` | 36,484 | — | `96c91a588c5c3c303628c7228b33a4cadb708e614f076d5aa8eebf8b7b32256a` | — |

### Bundled sounds (`assets/sounds/`) — 17 files

| Path | Size (bytes) | Dimensions (px) | SHA-256 | aHash (8×8) |
|---|---:|---|---|---|
| `assets/sounds/ai_response.wav` | 30,032 | — | `3f0f0b339715fe826663cd4de0b1b51ecf4b631567de99db2b9f75007cac131c` | — |
| `assets/sounds/appointment.wav` | 39,734 | — | `1d6919a8fe20dbe6e6960f8a2d3ad484bab241f896eefb68f2e388c09a77f4ce` | — |
| `assets/sounds/appointment_confirmed.wav` | 38,852 | — | `12d47c74afddcc535ac3fae9d1d4db5afb78a3ed1df4477080ca099f76fff1be` | — |
| `assets/sounds/appointment_request.wav` | 30,032 | — | `08092fdb7fb6b797c8c446f64d1b5c6b99045830f879808da54f10fef3cdddcc` | — |
| `assets/sounds/chime.wav` | 44,144 | — | `772b5735a6bd604c515c69716b80fbd593d9f89a37cd0f8d85e68d1e62833824` | — |
| `assets/sounds/doctor_reply.wav` | 27,386 | — | `6f0791e3f3b7e7608a83aa2cc40a80c42be5b24756cf10ef94cc138a8124abee` | — |
| `assets/sounds/error.wav` | 30,032 | — | `650ede08f9e8cb00068f3ddda304645c36e9de05b6eeedcd3437ee73089c9aa6` | — |
| `assets/sounds/message.wav` | 22,094 | — | `818992ffd458b528bfa8c6347d54418f4981d50114cff42f57d549fe5e540d59` | — |
| `assets/sounds/order.wav` | 31,796 | — | `e9b06b70c41adb8747a23e936657bb09a3d1e1538471016063f5e024b47d7bab` | — |
| `assets/sounds/payment.wav` | 27,386 | — | `170fa7a4ffab22e4a8dae403c81fb406f2baec7562e60f65e4828060d2fe80b6` | — |
| `assets/sounds/pop.wav` | 8,864 | — | `7c6361b9a798df336d33847e7fb9fdb5c4af5ef94fdf3b88ee2df5d6bf8396c1` | — |
| `assets/sounds/product_added.wav` | 17,684 | — | `b030d1a411574b9b91c6b0cdb82360c7d7fb3e64b38f385dac5a4c08f832c258` | — |
| `assets/sounds/report_received.wav` | 30,032 | — | `d31e903de002fcb800290624605d8d452460adf002711320579d79d5851651d9` | — |
| `assets/sounds/report_sent.wav` | 24,740 | — | `8919a2e6fe99d7133bd5eb97c082c9c70177bc5d51157b5e9528ba22c3a02a01` | — |
| `assets/sounds/security.wav` | 29,150 | — | `d68731b4addece693666a25b6b09e9a2175406e036a249b983f9dd5e92facd97` | — |
| `assets/sounds/success.wav` | 30,032 | — | `153dbc4c7f571b7015967ea0799c7dd5d337c5dfebe3fc008b224563135674af` | — |
| `assets/sounds/tap.wav` | 6,218 | — | `ea37242ae3898283898327e66cb54e6a9111e4f059770b8bfef19fed34daa763` | — |

### Platform icons and launch images (Android/iOS/macOS/web/Windows) — 36 files

| Path | Size (bytes) | Dimensions (px) | SHA-256 | aHash (8×8) |
|---|---:|---|---|---|
| `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` | 3,671 | 72×72 | `7c3116d2700e4e02fe42c5ac235fd073bcc0f83ad92d5b42b74d0bccbc1bfd27` | — |
| `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` | 2,399 | 48×48 | `944d3afc9b792921cb003b30e23789258271c4465dadc65c6cd81a8e6ae6a388` | — |
| `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` | 4,896 | 96×96 | `e70076d286492bdfe257915430728a8a0aa31b25de208f3dc18d591b1c261043` | — |
| `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` | 7,253 | 144×144 | `8efb6482cf32960d8bcff555ba92971314ddee8fe7c94748375d949edda5acdd` | — |
| `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` | 9,664 | 192×192 | `d12fd87edf313305c681d5e86d2da9e03e7a01912a5bb44686ec5440376064ee` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png` | 40,648 | 1024×1024 | `ad153be43e67b2ac3ba1a9a51636648c5f4e773ae53992b2d041e4f001300a98` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png` | 852 | 20×20 | `74e9d3b49052b6699e9f9db4113194160314726a40e1defe3e8c189aefd741e1` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png` | 1,923 | 40×40 | `fca00fe711ec24e4073262d2e49e16eceb8736c9e3e383f686d29a55ad5ff791` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png` | 3,055 | 60×60 | `a87af2fff91c9fb55072119bcd89f6e7e1817c72754272b833fa0550d496c2c6` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png` | 1,316 | 29×29 | `cbb674815e79abca2dd46229b152530b8b7e84ec81222f6137a8df5d72ce5bf3` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png` | 2,937 | 58×58 | `aff96c71c335e91e9ebb184198f2b666fc4141124bd10c989f7a7bc8dab0628a` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png` | 4,451 | 87×87 | `8cd46da38625595658d62028f1825b2d8ba7a2db922549d3aab3c72fea3ab337` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png` | 1,923 | 40×40 | `fca00fe711ec24e4073262d2e49e16eceb8736c9e3e383f686d29a55ad5ff791` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png` | 4,107 | 80×80 | `b644f988aab8d902814ca440887ff1f40823a5ef064c82067f1e8c5bb7111e97` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png` | 6,136 | 120×120 | `bea38d2022b7f7159849e2073cf8c0e4fbe0317cbe9da1e32e14cf5ca251df2b` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png` | 6,136 | 120×120 | `bea38d2022b7f7159849e2073cf8c0e4fbe0317cbe9da1e32e14cf5ca251df2b` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png` | 9,019 | 180×180 | `8810ef3bcf45388a7c1c4a71dbbeed138e2ab0c6a35b3e5bf7235c23b407c473` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png` | 3,754 | 76×76 | `ccbe977ee8e7a48d688d5508c46b9f6cb97bf3d992319c54fe6fd2f650a66435` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png` | 7,449 | 152×152 | `bfdecfdc518999551a083cf476945ceaa0dd269e49673dd68914f2d2d4c1f671` | — |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png` | 8,304 | 167×167 | `5910a4f0508e9545e4754a9eaf94b8c63502ff7f3e0ab52487fdba9546c7b5aa` | — |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png` | 68 | 1×1 | `93ae7d494fad0fb30cbf3ae746a39c4bc7a0f8bbf87fbb587a3f3c01f3c5ce20` | — |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png` | 68 | 1×1 | `93ae7d494fad0fb30cbf3ae746a39c4bc7a0f8bbf87fbb587a3f3c01f3c5ce20` | — |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png` | 68 | 1×1 | `93ae7d494fad0fb30cbf3ae746a39c4bc7a0f8bbf87fbb587a3f3c01f3c5ce20` | — |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png` | 102,994 | 1024×1024 | `6232e5815af17e25e0268b2fec7aea9e068cc92ec709e9605c2b31df4ff2a313` | — |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_128.png` | 5,680 | 128×128 | `15591f03f31313af6fd644ed0512106cc04365130b8b73244f1cfa6dddfb4400` | — |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_16.png` | 520 | 16×16 | `cc6928b5adfc00dbf526192e2705dd9af641cdf20ab4c6c7ca7cd4936dca59f0` | — |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png` | 14,142 | 256×256 | `416efd77cde932d42ef34168da24dd428a495b1f4f34bbbd125a18d2add186a2` | — |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_32.png` | 1,066 | 32×32 | `ae8c4458e41f1e28b1e851ed87d3268d4a0351ceea427fa2a84cc94ddfb6d4c5` | — |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_512.png` | 36,406 | 512×512 | `0a91c6c1bf242e54ee179e34629e9ef3e8a6d286c0fce01e302280a8be9277e6` | — |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_64.png` | 2,218 | 64×64 | `6ad229623498e5f1277800db3ab7cb11faf85eb2569e1213f7d8e55003c07b42` | — |
| `web/favicon.png` | 1,515 | 32×32 | `fa2185203509281b7db50f0bb0d4ccff6187c2737fb09ebbb6aeded47aef026d` | — |
| `web/icons/Icon-192.png` | 9,664 | 192×192 | `d12fd87edf313305c681d5e86d2da9e03e7a01912a5bb44686ec5440376064ee` | — |
| `web/icons/Icon-512.png` | 23,898 | 512×512 | `ea751706c2051b27020936f97f3ba8db4e0c48360b641abea0ac55caa9d0ecf5` | — |
| `web/icons/Icon-maskable-192.png` | 9,664 | 192×192 | `d12fd87edf313305c681d5e86d2da9e03e7a01912a5bb44686ec5440376064ee` | — |
| `web/icons/Icon-maskable-512.png` | 23,898 | 512×512 | `ea751706c2051b27020936f97f3ba8db4e0c48360b641abea0ac55caa9d0ecf5` | — |
| `windows/runner/resources/app_icon.ico` | 33,772 | 256×256 | `c098d3fc85cacff98b8e69811b48e9f0d852fcee278132d794411d978869cbf8` | — |

### Documentation UI-review images (`docs/ui-review/`) — 54 files

| Path | Size (bytes) | Dimensions (px) | SHA-256 | aHash (8×8) |
|---|---:|---|---|---|
| `docs/ui-review/after/admin.png` | 28,135 | 390×844 | `a3f424b0dde843fd1e3af7f245607e204e90399231d0ee0bcdce7fa93a1702a5` | — |
| `docs/ui-review/after/cart.png` | 18,375 | 390×844 | `81f33fcaa08161d493ac26fd96e4375046c2ae4d3ad71739dfc6f3f6723244bc` | — |
| `docs/ui-review/after/discover.png` | 70,933 | 390×844 | `d5004bac949ae439c3fae95145cbd01886c3942005e29a411effef59a736d3db` | — |
| `docs/ui-review/after/doctor_dashboard.png` | 41,670 | 390×844 | `15b5bf0789446c20070ac423664cb43112baa99b940022b0461bf0a2ecb87f5f` | — |
| `docs/ui-review/after/doctors.png` | 144,187 | 390×844 | `7854e0d3f5ad4bf269926d7a3ad1866e894ac2b22db875ec812fb9dde8635655` | — |
| `docs/ui-review/after/health.png` | 106,516 | 390×844 | `113a28a63d65a0bfc366f244dc6e2e4087b0bbb067e2356653444ed701bcf4a2` | — |
| `docs/ui-review/after/home.png` | 37,662 | 390×844 | `84a733f0364a700db155adc26ea8b8c9e855cc04aebfdb2363b775c4abab69ff` | — |
| `docs/ui-review/after/landing.png` | 55,503 | 390×844 | `d7389707afca7ef5c689da5e443c1fbe94e92719cbeedfb27977f3bf12bfda52` | — |
| `docs/ui-review/after/login.png` | 52,636 | 390×844 | `438a078c4cb3b1cf59cd27dbef82d9ca4e6c7ffee49a2688acce026d7a5bd27f` | — |
| `docs/ui-review/after/messages.png` | 20,540 | 390×844 | `022408c3f4fd5d10f9c5f9d6b74e3485d318819c7d6e066c22be4ee86ee8272b` | — |
| `docs/ui-review/after/my_pets.png` | 36,929 | 390×844 | `452399e44e46b18016b9831e552550664ef7d1005c867ba6fdfe386ab04af3a2` | — |
| `docs/ui-review/after/notification_settings.png` | 73,033 | 390×844 | `fd87498ea5e49d4da78904342c37054abf82eb4b299c8fab288c6969da0db44a` | — |
| `docs/ui-review/after/notifications.png` | 29,198 | 390×844 | `979f5a4128d0228a400c37b5c51e32cd75ac7e42461eba3ffaebc9a1bc977f49` | — |
| `docs/ui-review/after/profile.png` | 58,870 | 390×844 | `67f1051daaaad38ed2aa580b137106b0b521101d7f0d33e88561ee7dd22608fa` | — |
| `docs/ui-review/after/signup.png` | 57,825 | 390×844 | `3c46bb85e6aede287b4034389d53e2413ff538f79c1e46b59600bab8fb1e7432` | — |
| `docs/ui-review/after/sound.png` | 68,151 | 390×844 | `34053d1f613e003a783375feb1f753868558f37c5efcfdbe1f4c22b1d6f20e31` | — |
| `docs/ui-review/after/store.png` | 66,453 | 390×844 | `d3a61fa0ce9d651e3ab1ccfaba58654c3a39239600d8356ef0e8054bde71af19` | — |
| `docs/ui-review/after/theme.png` | 51,767 | 390×844 | `6315c758f160c70da986fc485ed8392da1fb5cef4b9c8ea225137b2cdab6423b` | — |
| `docs/ui-review/before/add_pet.png` | 104,054 | 390×844 | `540382473d072c9fd518f920be2505f479caa637d6ef9781bd9473d65b65f180` | — |
| `docs/ui-review/before/article.png` | 259,331 | 390×844 | `6a7263f8b24d1870ecc886d7758315040924f65f91a8e2165c6396cdb4f8da53` | — |
| `docs/ui-review/before/doctor_detail.png` | 265,228 | 390×844 | `b0b3f4a9cc72c446461cef8292a367576d71c3343cac6fd773f7da393135ae18` | — |
| `docs/ui-review/before/doctors.png` | 167,778 | 390×844 | `036eaa4474a9b6b6511dcbcde7cd0065bc178e82f2509ab3238eb400e8c47523` | — |
| `docs/ui-review/before/health_check.png` | 82,171 | 390×844 | `e58217f05934cb271f1c861aee80761fb51d7a0e8d6df8cd0801ca1ae81e5d36` | — |
| `docs/ui-review/before/home.png` | 169,910 | 390×844 | `85a8e129c019ed17722989fb166a5158b72c546bbed6dfacbfdcdc7c54d6b528` | — |
| `docs/ui-review/before/home_375.png` | 161,340 | 375×812 | `69dd112053962d235bf5c5b664f93ab84c440577b5c7624911b9e992c55db333` | — |
| `docs/ui-review/before/home_430.png` | 185,265 | 430×932 | `d9c4d14ca5c8293eff618afb30ce18d73fca9bd6373c9a9112b5a835293880e5` | — |
| `docs/ui-review/before/home_834.png` | 487,046 | 834×1112 | `6b176a187bf14046e270ad5c90d16a45e8d84372043d8b5952b85806e3cc0fb6` | — |
| `docs/ui-review/before/learn.png` | 42,830 | 390×844 | `7864edf283f6627ccd164d3b123b80f3ed0b53e367153ad95ba427887b897b10` | — |
| `docs/ui-review/before/login.png` | 24,370 | 390×844 | `8127df4478051733f6fc038ba1063389b76b1fec61a6a062b15de757325a2c88` | — |
| `docs/ui-review/before/my_pets.png` | 171,005 | 390×844 | `d418026c1a72de78986fddfe665c9a45e6b8c6a84b50b825c6d4f60754a519ed` | — |
| `docs/ui-review/before/pet_detail.png` | 165,983 | 390×844 | `d2fd39c417d4385338a60c7a6cdc0333c8d535a832ace7ae4a550f49811e4cfa` | — |
| `docs/ui-review/before/profile.png` | 57,409 | 390×844 | `5edf22dc9592cdfcabadc96136bc329995b6e4aec56aa3d2c9c45582def01172` | — |
| `docs/ui-review/before/signup.png` | 37,182 | 390×844 | `c89a2cb054197606110bfb283876c432d3848497c32b6b3bd0d7fa745ba21aa4` | — |
| `docs/ui-review/before/welcome.png` | 47,140 | 390×844 | `540b2f7729f6fa2ee37c1e30fb4c6ec08bd19c52972c408502ec7136d1ec4d61` | — |
| `docs/ui-review/current/add_pet.png` | 104,054 | 390×844 | `540382473d072c9fd518f920be2505f479caa637d6ef9781bd9473d65b65f180` | — |
| `docs/ui-review/current/article.png` | 259,331 | 390×844 | `6a7263f8b24d1870ecc886d7758315040924f65f91a8e2165c6396cdb4f8da53` | — |
| `docs/ui-review/current/doctor_detail.png` | 265,228 | 390×844 | `b0b3f4a9cc72c446461cef8292a367576d71c3343cac6fd773f7da393135ae18` | — |
| `docs/ui-review/current/doctors.png` | 167,778 | 390×844 | `036eaa4474a9b6b6511dcbcde7cd0065bc178e82f2509ab3238eb400e8c47523` | — |
| `docs/ui-review/current/health_check.png` | 82,171 | 390×844 | `e58217f05934cb271f1c861aee80761fb51d7a0e8d6df8cd0801ca1ae81e5d36` | — |
| `docs/ui-review/current/home.png` | 169,910 | 390×844 | `85a8e129c019ed17722989fb166a5158b72c546bbed6dfacbfdcdc7c54d6b528` | — |
| `docs/ui-review/current/home_375.png` | 161,340 | 375×812 | `69dd112053962d235bf5c5b664f93ab84c440577b5c7624911b9e992c55db333` | — |
| `docs/ui-review/current/home_430.png` | 185,265 | 430×932 | `d9c4d14ca5c8293eff618afb30ce18d73fca9bd6373c9a9112b5a835293880e5` | — |
| `docs/ui-review/current/home_834.png` | 487,046 | 834×1112 | `6b176a187bf14046e270ad5c90d16a45e8d84372043d8b5952b85806e3cc0fb6` | — |
| `docs/ui-review/current/learn.png` | 42,830 | 390×844 | `7864edf283f6627ccd164d3b123b80f3ed0b53e367153ad95ba427887b897b10` | — |
| `docs/ui-review/current/login.png` | 24,370 | 390×844 | `8127df4478051733f6fc038ba1063389b76b1fec61a6a062b15de757325a2c88` | — |
| `docs/ui-review/current/my_pets.png` | 171,005 | 390×844 | `d418026c1a72de78986fddfe665c9a45e6b8c6a84b50b825c6d4f60754a519ed` | — |
| `docs/ui-review/current/pet_detail.png` | 165,983 | 390×844 | `d2fd39c417d4385338a60c7a6cdc0333c8d535a832ace7ae4a550f49811e4cfa` | — |
| `docs/ui-review/current/profile.png` | 57,409 | 390×844 | `5edf22dc9592cdfcabadc96136bc329995b6e4aec56aa3d2c9c45582def01172` | — |
| `docs/ui-review/current/signup.png` | 37,182 | 390×844 | `c89a2cb054197606110bfb283876c432d3848497c32b6b3bd0d7fa745ba21aa4` | — |
| `docs/ui-review/current/welcome.png` | 47,140 | 390×844 | `540b2f7729f6fa2ee37c1e30fb4c6ec08bd19c52972c408502ec7136d1ec4d61` | — |
| `docs/ui-review/icon-candidates/candidate-a.png` | 11,886 | 1024×1024 | `6e42ced785656bd391299ff64676140e9ac1f0913bf16e6c7f0e4444e5aa0dbc` | — |
| `docs/ui-review/icon-candidates/candidate-b.png` | 11,898 | 1024×1024 | `7f445097e0fd77c11de2bf50b88e3b4c0287a7691629c4bb0f2f62256a9299db` | — |
| `docs/ui-review/icon-candidates/candidate-c.png` | 11,648 | 1024×1024 | `89057880b56c78638af4cc082f6d7aefafd1d8d3bffeab4571cb3ffe9044a4da` | — |
| `docs/ui-review/icon-candidates/final-icon-1024.png` | 40,648 | 1024×1024 | `ad153be43e67b2ac3ba1a9a51636648c5f4e773ae53992b2d041e4f001300a98` | — |

### Test failure images (`test/failures/`) — 32 files

| Path | Size (bytes) | Dimensions (px) | SHA-256 | aHash (8×8) |
|---|---:|---|---|---|
| `test/failures/discover_isolatedDiff.png` | 105,602 | 390×844 | `336ce31f5e7f061a43fa15879f0c97b10a77ae557a16a89e9859dd950fe16a34` | — |
| `test/failures/discover_maskedDiff.png` | 117,705 | 390×844 | `99454318756eb3b77e6133260d2c134b9f881c95b0090fb7eeab872278cad90a` | — |
| `test/failures/discover_masterImage.png` | 107,365 | 390×844 | `315bbaf05e976a739bcfb0bee4ab7bb5915aa65057219b50503db26ff72fc311` | — |
| `test/failures/discover_testImage.png` | 70,933 | 390×844 | `d5004bac949ae439c3fae95145cbd01886c3942005e29a411effef59a736d3db` | — |
| `test/failures/doctor_dashboard_isolatedDiff.png` | 36,035 | 390×844 | `c59edfae2cce59428cea547ad249da0447578b34da395778ff84d6e315f1407e` | — |
| `test/failures/doctor_dashboard_maskedDiff.png` | 66,017 | 390×844 | `befe3d21a0843114a307895f10c9acb70a73b2910ce03762446e87a3e2d4a6c3` | — |
| `test/failures/doctor_dashboard_masterImage.png` | 62,547 | 390×844 | `39f9d5fecdb7fb4e9c75a49248786ee09391d07c7cd9d5ebec35207016f8759c` | — |
| `test/failures/doctor_dashboard_testImage.png` | 41,670 | 390×844 | `15b5bf0789446c20070ac423664cb43112baa99b940022b0461bf0a2ecb87f5f` | — |
| `test/failures/doctors_isolatedDiff.png` | 123,348 | 390×844 | `947a696d336f798818bf5054697b6dfea9918b008d2d453045e3a14c429791ec` | — |
| `test/failures/doctors_maskedDiff.png` | 157,458 | 390×844 | `e2907345969167a721c2681d81cda522924fa511f4da30d95d817e2c4e37aade` | — |
| `test/failures/doctors_masterImage.png` | 145,011 | 390×844 | `3fd3cbda554573efcb4413b21d2f993d7c741c0f79ef8fc6f93942ad394a6af0` | — |
| `test/failures/doctors_testImage.png` | 144,187 | 390×844 | `7854e0d3f5ad4bf269926d7a3ad1866e894ac2b22db875ec812fb9dde8635655` | — |
| `test/failures/health_isolatedDiff.png` | 77,094 | 390×844 | `c2b7a9c10e640d04c0db99408425e90b45daca82cdb342e8e55fe3f45e6fd7f4` | — |
| `test/failures/health_maskedDiff.png` | 107,711 | 390×844 | `4d051bbabfbc2c0cb7debec95b37bd2ffdd3c6b178d7f2af2e167b95ef04ecb0` | — |
| `test/failures/health_masterImage.png` | 106,624 | 390×844 | `95859169e2b375df2af976f0dd4265dddad416a7056b27e8108166e58d49310e` | — |
| `test/failures/health_testImage.png` | 106,516 | 390×844 | `113a28a63d65a0bfc366f244dc6e2e4087b0bbb067e2356653444ed701bcf4a2` | — |
| `test/failures/home_isolatedDiff.png` | 183,269 | 390×844 | `31e7ba0e9ed2de4ade42c25782f5667bf2552651808446aca660786c9c91fcab` | — |
| `test/failures/home_maskedDiff.png` | 216,930 | 390×844 | `dc401a4a9091a326a05902c9342ea8dc38015b5ead4dad47e092ce2e768c5514` | — |
| `test/failures/home_masterImage.png` | 217,942 | 390×844 | `ef11b9219629dbd295511ea0ef14459654cb18989b2a210e22096454944d624a` | — |
| `test/failures/home_testImage.png` | 37,662 | 390×844 | `84a733f0364a700db155adc26ea8b8c9e855cc04aebfdb2363b775c4abab69ff` | — |
| `test/failures/my_pets_isolatedDiff.png` | 168,567 | 390×844 | `08005b9a58cbb63ada8aad4171ad349304ac9868a4cdec2514449ef47b599dfe` | — |
| `test/failures/my_pets_maskedDiff.png` | 188,211 | 390×844 | `34c1a7546874fbca8a6f8035a84968a2a53ad75ef409d781bc8b3c6ba44a7a97` | — |
| `test/failures/my_pets_masterImage.png` | 189,663 | 390×844 | `96f09ba03beceeccb28ded317bffdc8e4152b431f7c576e4a9e6410f18d998ca` | — |
| `test/failures/my_pets_testImage.png` | 36,929 | 390×844 | `452399e44e46b18016b9831e552550664ef7d1005c867ba6fdfe386ab04af3a2` | — |
| `test/failures/profile_isolatedDiff.png` | 84,723 | 390×844 | `e8a99df7d80a116b1e87b8218d07e0595c977151c575955e3f999fed3b05f48d` | — |
| `test/failures/profile_maskedDiff.png` | 84,462 | 390×844 | `9e534233caaf28ca500bcc524c98ef38465176738c3610914f76210b69703d15` | — |
| `test/failures/profile_masterImage.png` | 55,214 | 390×844 | `d6f17b9f5544aa56fe68c184c236909968da75eef2234079ac87a8787fdf2c12` | — |
| `test/failures/profile_testImage.png` | 58,870 | 390×844 | `67f1051daaaad38ed2aa580b137106b0b521101d7f0d33e88561ee7dd22608fa` | — |
| `test/failures/store_isolatedDiff.png` | 21,547 | 390×844 | `5b8f99e34465af037aa7e652ed49c607b6fc7652cb28adc3214372230791cdb8` | — |
| `test/failures/store_maskedDiff.png` | 70,163 | 390×844 | `c963cdbe980c379f120879b08d603073eb8d533fa3b97a692ecd351a2e2a0732` | — |
| `test/failures/store_masterImage.png` | 66,410 | 390×844 | `e66e4284ebd96bd3628562defdac6b5e95aa4fc39f7db263c64355e8d7845a45` | — |
| `test/failures/store_testImage.png` | 66,453 | 390×844 | `d3a61fa0ce9d651e3ab1ccfaba58654c3a39239600d8356ef0e8054bde71af19` | — |
