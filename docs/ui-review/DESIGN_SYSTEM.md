# VetAware AI — Design System (Burgundy / Ivory)

Reference language: warm listing/detail/filter mobile screens translated to
pet care. No copied branding/content.

## Tokens (lib/theme/app_theme.dart)
- Background #F8F5F0 · Surface #FFFEFC · Primary #781F2A · PrimaryDark #57151D
- Text #211D1B · Secondary #817873 · Border #E9E1D9 · SoftAccent #F0E5E2
- ChipFill #F1EAE3 · FieldFill #F5EFE8 · Star #F2A93B
- Radius: card 20, photo 16, field 16, pill 999 · Screen padding 20 · Section gap 28
- Font: Manrope (bundled TTF 400/500/600/700/800, OFL; no new dependency)
- Headings 800 weight, tight letter-spacing; body 400/500, muted secondary.

## Components
- Burgundy pill primary button; outlined pill secondary (accent border)
- Segmented control / chips / slider / checkbox / switch: burgundy selected
- Floating frosted pill bottom nav, burgundy active pill, white icon+label
- Listing card: large photo, bold title + heart, muted meta, info chips
- Detail: large rounded photo, overlay circular actions, chips row, About,
  checkmark list, outlined + burgundy pill CTA row
- Filter: segmented control, pill options, checkbox rows, slider

## Screen inventory
Welcome, Login, Sign Up, Home, My Pets, Add/Edit Pet, Pet Detail,
Health Check (3-step), Learn + Article Detail, Doctors + Doctor Detail
(sample-labelled), Profile, MainShell (floating nav), route-error screen.

## Accent themes
Default Burgundy; user-selectable Yellow/Lavender/Emerald/Warm Orange in
Profile (persisted). Surfaces/typography never change.
