# ByteWatch — Distribution & Launch Plan

## Goal
Get ByteWatch to people on **metered / hotspot** connections who need **today + historical per-app usage** — starting **without** Apple Developer Program ($99/yr).

## Constraint (current)
No Apple Developer membership for now → **no Developer ID signing / notarization**.  
Gatekeeper will warn on downloaded `.app` builds. That’s OK for an honest OSS beta if we document it clearly.

When you can afford the membership later, Phase N (notarization) slots in without changing the product.

---

## Recommended path now: “Open-source first”

```mermaid
flowchart TD
  Repo[Public_GitHub_repo] --> BuildFromSource[Build_with_Xcode_docs]
  Repo --> UnsignedRelease[Optional_unsigned_DMG_or_ZIP]
  UnsignedRelease --> GatekeeperDocs[Right_click_Open_instructions]
  Repo --> Community[HN_Reddit_MacApps_Show_HN]
  Community --> Feedback[Issues_and_PRs]
  Feedback --> Improve[Polish_v0.x]
  Improve --> DevAccount[Later_Apple_Developer_when_affordable]
  DevAccount --> Notarize[Sign_notarize_Homebrew]
```

**Primary install method (trustworthy, free):** clone + build in Xcode (or one `xcodebuild` command).  
**Secondary:** unsigned Release zip/dmg with big “first open” Gatekeeper instructions.  
**Defer:** Homebrew Cask (many users/maintainers expect notarized apps) and Mac App Store.

---

## Phase 1 — Make the project public (this week)

1. `git init` + first commit (exclude `build/`)
2. Create **public** GitHub repo (KaleoTechSolutions or personal)
3. Push `main`
4. Upgrade README:
   - Who it’s for (hotspot / metered Mac users)
   - Screenshots / short GIF
   - **Build from source** (primary)
   - Honest limitations (sampling; only while running; not a firewall)
   - Privacy: local SQLite only, no telemetry
5. Add `CONTRIBUTING.md` + GitHub Issue templates
6. Tag `v0.1.0` as “public beta”

**Success:** strangers can clone, build, run.

---

## Phase 2 — Optional unsigned binary (nice-to-have)

For people who don’t want Xcode:

1. CI or local script produces `ByteWatch.app` zip
2. Attach to GitHub Release `v0.1.0`
3. README section **Installing a downloaded build**:

```text
1. Unzip
2. Move ByteWatch.app to Applications
3. Right-click ByteWatch → Open → Open
   (Gatekeeper blocks unsigned apps once; this is expected)
```

Also document:

```bash
xattr -dr com.apple.quarantine /Applications/ByteWatch.app
```

Be explicit: **unsigned = you’re trusting the GitHub release artifacts**. Prefer building from source when possible.

**Skip Homebrew** until notarized — unsigned casks get pushback and poor UX.

---

## Phase 3 — Find users without paid ads

Audience: Mac + phone hotspot / capped Wi‑Fi / digital nomads / students.

| Channel | Angle |
|---------|--------|
| Show HN | “Free OSS Mac menu-bar data usage monitor (today + history)” |
| r/MacApps | Soft launch + build instructions; follow self-promo rules |
| r/digitalnomad / travel forums | Hotspot data waste story (Warp update anecdote works) |
| Twitter/X / LinkedIn | 20s screen recording of Today view |
| GitHub Topics | `macos`, `menu-bar`, `network-monitor`, `open-source` |
| AlternativeTo | List vs TripMode as free OSS alternative |

**Positioning line:**  
> TripMode-like *visibility* for today/history — free, open source, local-only. Not a firewall.

---

## Phase 4 — Grow trust on a $0 budget

1. Keep releases small and tagged; changelog in GitHub Releases
2. Respond to Issues quickly (this *is* marketing for OSS)
3. Add a simple GitHub Pages or README-only landing (download + build links)
4. Collect testimonials / “works on macOS 15/26” notes from early users
5. Optional: “Verified build” script (checksums of release zip published in Release notes)

---

## Phase N — When Developer Program is affordable (later)

Do **not** block launch on this.

1. Enroll in Apple Developer Program  
2. Developer ID Application certificate  
3. Sign + notarize + staple  
4. Replace Release assets with notarized DMG  
5. Submit Homebrew Cask  
6. Optionally Sparkle auto-update  

Same repo, same brand — just better install UX.

---

## What we will *not* do for now

- Pay for Developer Program before you’re ready  
- Promise “double-click install with no warnings”  
- Mac App Store  
- Paid promotion  

---

## Concrete next actions (in order)

1. Initialize git + push public GitHub repo  
2. Flesh out README (build steps, Gatekeeper note, screenshots)  
3. Tag `v0.1.0`  
4. Optional: attach unsigned zip to that Release  
5. One launch post (Show HN or r/MacApps)  
6. Revisit notarization when budget allows  

---

## Success metrics (first 30 days, free path)

- Repo is public and builds cleanly on a second Mac  
- ≥1 external Issue or star from someone who isn’t you  
- Clear install path documented (source-first)  
- You have a list of real UX bugs from hotspot use
