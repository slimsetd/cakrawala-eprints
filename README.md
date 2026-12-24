# CAKRAWALA — Scholarly Discovery Theme

<!-- DIFOSS-DOWNLOADS-START -->
## GitHub Usage Statistics

| Indicator | Count |
|---|---:|
| Source / Release ZIP Downloads | 1 |
| Total Release Asset Downloads | 2 |
| Git Clones (14 days) | 0 |
| Unique Cloners (14 days) | 0 |
| Repository Views (14 days) | 0 |

Last updated: 2026-12-24 02:15 UTC

Source: GitHub API. These metrics indicate distribution
and repository activity, not confirmed installations.
<!-- DIFOSS-DOWNLOADS-END -->


**Version 1.0.0 — initial public release candidate**

CAKRAWALA is a search-oriented academic discovery theme for EPrints 3.4.7 with Bazaar enabled, developed by the Difoss Development Team. Its warm-paper and deep-green editorial design emphasizes discovery, search and collection navigation.

## Main features

- Logo-only institutional branding; the institution's existing site logo is used. The repository name remains available to assistive technology.
- Responsive homepage, public and internal templates, with native search, browse, user account and repository links.
- Refined platform attribution with responsive spacing and preserved EPrints and Difoss credits.
- Guarded activation and deactivation; no modifications to EPrints core, deposited metadata, documents or database schema.
- No external JavaScript libraries or fonts.

## Requirements and compatibility

EPrints 3.4.7, with Bazaar enabled. Development version 0.1.0 was built, installed and activated in Ubuntu WSL. This public candidate should be verified in a test archive before production use. Other EPrints versions and institutional configurations have not been certified.

Use the repository's normal site logo configuration; upload a suitable institutional logo including its name if desired. CAKRAWALA intentionally does not render a second visible repository-name wordmark beside the logo.

## Installation

Download the .epm from Releases. Back up the repository configuration and ensure no competing theme is enabled in the target archive. Run these from the EPrints installation directory as the EPrints service user, replacing ARCHIVE_ID and the package path as appropriate:

```bash
ingredients/bazaar/tools/epm install /path/to/cakrawala_theme-1.0.0.epm
ingredients/bazaar/tools/epm enable ARCHIVE_ID cakrawala_theme
bin/generate_static ARCHIVE_ID --reload
```

Have the system administrator validate the Apache configuration and restart Apache. Verify the homepage, search, browse, record details and authenticated deposit screens. Regenerate browse views or record pages if they retain the previous theme. The controller refuses to overwrite an existing custom homepage or another active theme; do not bypass its safeguards.

## Deactivation

```bash
ingredients/bazaar/tools/epm disable ARCHIVE_ID cakrawala_theme
bin/generate_static ARCHIVE_ID --reload
```

Restart Apache. For uninstalling, first disable CAKRAWALA in every archive, then use the native EPM uninstall command. Do not manually delete package state or configuration.

## Credits and licence

Difoss Development Team — LGPL-3.0-only for Difoss contributions. Upstream notices and licensing terms are retained in NOTICE.md and LICENSES/.

- Lead Developer: Dwi Fajar Saputra (dwifajar@upnvj.ac.id)
- Technical Support: halo@setiadifoss.org
- Website: https://holding.setiadifoss.org
- YouTube: https://youtube.com/@difoss
- Planned public repository: https://github.com/slimsetd/cakrawala-eprints

Independent community theme; no official EPrints endorsement is implied.
