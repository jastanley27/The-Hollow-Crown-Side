# v009 upload/build checklist

- Upload the extracted repository contents, not the ZIP file itself.
- Keep `.github/workflows/build.yml`; it is the GitHub Actions build definition.
- The workflow regenerates `assets.asm` and validates the tile/sprite counts before assembly.
- A successful run publishes the `THE_HOLLOW_CROWN` artifact containing `THE_HOLLOW_CROWN.sfc`.
- The audio uploader has bounded timeouts in v009. The Chopin WAV/MIDI are included for reference and future conversion. They are not played by the ROM yet; the embedded SPC700 code remains a diagnostic tone driver.
