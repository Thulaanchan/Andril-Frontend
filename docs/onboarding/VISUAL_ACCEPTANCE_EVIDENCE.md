# ANDRIL onboarding visual acceptance evidence

Date: 2026-12-02 (Asia/Colombo)
Branch: Member-2
Rendering: Flutter widget test engine at 412 × 892 logical pixels, 2× device pixel ratio, Windows Arial/Times test fonts and bundled Material icons. These are **not Android device screenshots**. The test fixture uses synthetic policy metadata; it does not represent a live backend response.

Each comparison PNG places the user-supplied reference on the left and the current Flutter widget render on the right. References were resized to 412 × 892 for inspection only. Screens 04–08 reference images include a phone frame, status bar, and navigation bar; the widget renders do not. Do not interpret these pairs as pixel-diff scores.

| Screen | Comparison | Visual review |
| --- | --- | --- |
| 01 Splash | [side by side](visual_evidence/screen_01_comparison.png) | Shared pale mint background and logo/dots render. Existing emblem is smaller and separate serif wordmark differs from supplied brush wordmark. |
| 02 Language | [side by side](visual_evidence/screen_02_comparison.png) | Cards, selection, info note, and button fit without normal scrolling. Reference cards/type are larger. Windows capture font lacks Tamil/Sinhala glyphs; localization layout tests passed, but native glyph appearance is unverified. |
| 03 Welcome | [side by side](visual_evidence/screen_03_comparison.png) | Uses supplied module illustrations in overlapping circles and retains actions. Reference uses photographic circles unavailable as isolated assets; current showcase and logo are smaller. |
| 04 Registration | [side by side](visual_evidence/screen_04_comparison.png) | Form order, consent, and Google action retained. Reference has larger header/forms and a cyan wave composition. Current controls are denser. |
| 05 Verification | [side by side](visual_evidence/screen_05_comparison.png) | Six OTP fields and security notice render. Reference adds an email info panel and uses substantially more vertical space. Functional wording remains tied to the real verification flow. |
| 06 Login | [side by side](visual_evidence/screen_06_comparison.png) | Login/Google/recovery actions and privacy note render. Reference places fields lower and uses a larger hero and bottom wave. |
| 07 Recovery | [side by side](visual_evidence/screen_07_comparison.png) | Email form, guidance, and back action render. Reference has larger hero and more vertical spacing. |
| 08 Reset | [side by side](visual_evidence/screen_08_comparison.png) | Password fields, policy guidance, and update action render. Reference places fields lower and uses larger controls. |
| 09 Eligibility | [side by side](visual_evidence/screen_09_comparison.png) | Age notice, policy links, DOB, gender, and consent controls render with synthetic policy documents. Reference has a detailed illustration; current icon is a compact approximation. Continue remains disabled until required inputs and genuine policy readiness. |
| 10 Modules | [side by side](visual_evidence/screen_10_comparison.png) | Native PageView, arrows, dots, preview tour, selected state, and supplied illustrations render. Card proportions are closer; reference uses broken gray image placeholders and an extra bottom tour status pill. Current render uses functional original art. |

## Acceptance status

The ten Flutter widget renders and side-by-side pairs exist. Responsive and 1.3× text tests passed. Android device capture remains unavailable because the emulator previously reported insufficient free RAM (needed 4096 MB; available 2853 MB) and lower-memory attempts could not initialize ADB. No Android device screenshots are claimed. Visual differences above remain, so this work is submitted as a **draft PR** for visual review.

Current render directory: E:\ANDRIL_ONBOARDING_UI_POLISH\CURRENT_WIDGET_SCREENSHOTS
Comparison directory: E:\ANDRIL_ONBOARDING_UI_POLISH\REFERENCE_COMPARISONS
Source reference: C:\Users\94752\OneDrive\Desktop\final m2 screens\final onboarding screens.zip
