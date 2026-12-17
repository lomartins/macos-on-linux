# macOS on Linux: Recovery notes and a supported KMP workflow

**Develop shared Kotlin and Android code on Linux. Build and run iOS on a supported Mac.**

- [GitHub Pages guide (pt-BR)](https://lomartins.github.io/macos-on-linux/). [Preview source](docs/index.html).
- [Reproducible tutorial (English)](TUTORIAL.md) covers SSH, Screen Sharing, toolchain checks, Android/JVM tests, and an iOS Simulator build, install, and launch.
- [Sanitized Recovery measurements (CSV)](docs/recovery.csv) records what the VM experiment actually observed.

## What the experiment observed

| Guest | Recovery first observed by |
| --- | ---: |
| macOS Ventura 13.6 | 79 s |
| macOS Sonoma 14 | 74 s |

Both QEMU/KVM guests used 4 vCPU and 4 GiB, with no applied AMD patch and no GPU acceleration. The values are upper bounds from the first check showing Recovery, not benchmarks. On Ventura, the experiment stopped at the Apple Software License Agreement without accepting it. No installed desktop, Xcode, KMP build, or iOS Simulator was verified in either VM. The Mac workflow is a recommendation and the tutorial commands are examples, not results from the experiment.

## Preview or publish the static site

From the repository root, preview only the Pages directory:

```sh
python3 -m http.server 8000 --bind localhost --directory docs
```

Open `http://localhost:8000/`. No build step, analytics, API, or server-side clipboard handling is needed. For deployment, [configure the Pages publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site) to **Deploy from a branch → `main` → `/docs`** and verify the deployed URL. `docs/.nojekyll` serves the static files as written.

This project does not distribute Apple software, VM images, installers, firmware, launchers, or screenshots. No repository license has been selected.
