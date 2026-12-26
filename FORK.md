# Snapmaker Orca fork: filament weight in grams with Imperial units

Dec 26, 2026

## What it does

With Preferences > Units set to Imperial, sizes, scaling and filament length stay in inches, but filament weight after slicing shows in grams instead of ounces. Everything else is stock Snapmaker Orca 2.5.0 (Snapmaker's main branch at commit 4f3c591, Dec 24, 2026).

Status: built and tested by Brian on Windows, works as intended.

## Where it lives

- Fork: https://github.com/briangx92/OrcaSlicer (public fork of Snapmaker/OrcaSlicer)
- Branch: `metric-sliced-results`
- Windows build (installer and portable zip): https://github.com/briangx92/OrcaSlicer/releases/tag/metric-sliced-V2.5.0-build3
- Installer: https://github.com/briangx92/OrcaSlicer/releases/download/metric-sliced-V2.5.0-build3/Snapmaker_Orca_Windows_Installer_V2.5.0.exe

The installer goes to the same folder as the official app, so it replaces it.

## The code change

Commit 37998cb on the branch (it supersedes an earlier commit, d3463ac, that also turned filament length metric).

`src/slic3r/GUI/GCodeViewer.cpp`, 4 places (the sliced preview's weight conversion):

```diff
-    double unit_conver = imperial_units ? GizmoObjectManipulation::oz_to_g : 1.0;
+    double unit_conver = 1.0; // Fork: weight always in grams
```

`src/slic3r/GUI/GCodeViewer.cpp`, 28 labels, for example:

```diff
-    imperial_units ? "%.2f in\n%.2f oz" : "%.2f m\n%.2f g"
+    imperial_units ? "%.2f in\n%.2f g"  : "%.2f m\n%.2f g"
```

`SendToPrinter.cpp`, `SelectMachine.cpp`, `SendMultiMachinePage.cpp`, one place each:

```diff
-    if (wxGetApp().app_config->get("use_inches") == "1") {
+    if (false) { // Fork: filament weight always in grams
```

Not changed: the Preferences label still reads "Imperial (in, oz)", left as is so translations don't break.

## How it builds

The workflow `.github/workflows/build_windows_fork.yml` runs on every push to `metric-sliced-results` and can also be started from the Actions tab (Build Windows (fork) > Run workflow). It builds Windows only:

1. Restores the compiled dependencies from cache, or builds them (about 55 minutes) and saves them.
2. Builds the slicer (about an hour).
3. Makes the NSIS installer and a portable zip.
4. Uploads both as build artifacts and attaches them to a new pre-release on the fork.

Public fork, so the builds use no paid GitHub minutes. The deps cache is rebuilt whenever Snapmaker changes anything under `deps/`.

## Keeping up with Snapmaker's updates

1. On the fork's main page, press Sync fork to pull Snapmaker's latest `main`.
2. Rebase or merge `metric-sliced-results` onto the new `main` and push. The push starts a new build.
3. If a future Snapmaker release moves the weight code, the same idea applies: find where `use_inches` picks ounces and make weight use grams. Upstream OrcaSlicer has already moved part of it into a `format_compact_weight()` helper in GCodeViewer.cpp.

## Code signing (self-signed), in progress

Waiting on: Brian runs the certificate script and saves the two GitHub secrets. The signing workflow change is ready but not pushed yet; pushing it starts the signed build.

Steps on the PC:

1. On the fork, open Settings > Secrets and variables > Actions.
2. In a normal (not admin) PowerShell window, run the script below. Read it first if you like: https://github.com/briangx92/OrcaSlicer/blob/metric-sliced-results/scripts/fork/new-signing-cert.ps1. When Windows asks whether to install the certificate, press Yes.

   ```
   irm https://raw.githubusercontent.com/briangx92/OrcaSlicer/metric-sliced-results/scripts/fork/new-signing-cert.ps1 | iex
   ```

3. When the key is on the clipboard, add a repository secret `WINDOWS_SIGN_PFX_BASE64`, paste, save, press Enter in PowerShell. Then do the same for `WINDOWS_SIGN_PFX_PASSWORD`.

What the script does: creates a certificate named "Brian (Snapmaker Orca fork)" that is limited to code signing and valid 5 years, trusts it for your Windows user only (Trusted Root and Trusted Publishers in your user's store), copies the key and password to the clipboard one at a time, then deletes the key from the PC. The public certificate stays at `Documents\OrcaSigning\orca-signing.cer`.

What signing changes:

- The exe and installer show a valid signature from "Brian (Snapmaker Orca fork)" in Properties > Digital Signatures.
- The installer's admin prompt should show that name instead of Unknown publisher. Not tested yet. If it still says Unknown, import the .cer into the machine-wide Trusted Root store from an admin PowerShell.

What it doesn't change:

- The "Windows protected your PC" screen still appears on freshly downloaded copies. It's based on download reputation, which a self-signed certificate doesn't earn. Right-click the file > Properties > Unblock skips it.

Trade-off: anyone with the private key could sign programs your PC trusts as yours. The key exists only in the fork's GitHub secrets, which only that fork's workflows can read.

## Feature request for upstream (approved, Brian posts it)

Post on github.com/OrcaSlicer/OrcaSlicer: New issue > Feature Request / Enhancement. No existing request for this was found.

**Title:** Option to show filament weight in grams while Units is set to Imperial

**Is there an existing issue:** I have searched the existing issues (tick)

**Is your feature request related to a problem?**
The Units preference switches filament weight along with dimensions, so with Imperial selected the sliced results show weight in ounces. Filament is sold and labeled by weight in grams (1 kg, 250 g spools), so grams are what you compare against the spool. It's easy to see that 750 g is left on a 1 kg spool, but 26.46 oz out of 35.27 oz doesn't match anything on the label. Right now the only way to get grams is to switch the whole app to Metric, which also changes model sizes and scaling.

**Which printers will be beneficial to this feature?** All

**Describe the solution you'd like**
A separate setting in Preferences next to Units, for example "Filament weight: Follow units / Always grams". With "Always grams", the weight shown after slicing (preview legend, all-plates summary, send-to-printer dialogs) uses grams, while sizes, scaling and filament length keep following Units.

The weight unit currently comes from the same use_inches flag in a few places, so this looks like a small change:
- src/slic3r/GUI/GCodeViewer.cpp: format_compact_weight() and the unit_conver = imperial_units ? oz_to_g : 1 lines
- src/slic3r/GUI/SendToPrinter.cpp, SelectMachine.cpp, SendMultiMachinePage.cpp: the "%.2f oz" branches
- src/slic3r/GUI/Preferences.cpp: the Units combo box, where the new option would sit

**Describe alternatives you've considered**
1. Switching Units to Metric every time I check filament use, then back.
2. Converting ounces to grams by hand.
3. Building my own copy with the ounce branches forced to grams. It works as expected, but it means maintaining a fork for one setting.

**Additional context:** blank, or a screenshot of the sliced preview.
