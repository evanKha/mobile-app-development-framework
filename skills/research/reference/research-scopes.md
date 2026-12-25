# Research scopes

Reference for `/mobile:research`. Use it to frame questions for `mobile:market-researcher` and to check its output.

## Source priority
1. **Official / primary** (can be Verified): vendor documentation and release notes, App Store and Google Play listings and policy pages, Apple Developer and Android Developers sites, W3C, OWASP, government or regulator pages, the competitor's own website for its own pricing and features.
2. **Reputable secondary** (Reported): established industry publications, analyst reports with a named methodology, peer-reviewed papers.
3. **Weak** (Unverified at best): blogs, forums, social posts, AI-generated summaries, undated pages. Use only as leads to an official source. Exception: store reviews and community posts are Reported evidence of what users say they feel (themes, with the number of posts read), never of how a product works or how common a problem is.

Store listings, prices and policies change. Every row records the access date.

## market
- Who is the audience, which segments, in which regions?
- What public demand signals exist (search interest, community size, published surveys) and what is their source?
- Which business models do comparable apps use, and which store rules constrain them (in-app purchase rules, subscription rules, fees)? Store rules must come from the current store policy pages.
- Output: segments table, demand signals with sources, business-model constraints with policy links.
- If no reliable market size exists, write "unknown" — never estimate one.

## competitors
- Which apps and non-app substitutes solve the same problem? Include the "do nothing / manual" option.
- Per competitor: platforms, key features (from the listing or official site), pricing model, notable review themes (with links to the listing), last update date if shown.
- Output: the competitor matrix in the template, plus gaps and differentiators labelled as Assumption unless the evidence shows them.

## technology
- Which APIs, SDKs, services or libraries provide the needed capability?
- Current stable version, licence, maintenance activity (last release date), platform support, pricing or quota (from the vendor page).
- Output: the "Technology and API landscape" table. Do not recommend a dependency; `/mobile:architect` decides, and adding it needs approval (safety rule 6).

## feasibility
- For each capability (background location, BLE, health data, payments, push, camera, files, widgets, background tasks): supported yes / no / partial on each target platform, with the OS limit and the official page.
- Store-policy feasibility: does a store rule restrict the use case? Link the policy section.
- Cross-platform stacks: is a maintained plugin/module available, or is custom native code required? Read only the adapters of the platforms in question: `${CLAUDE_PLUGIN_ROOT}/platforms/<id>/ADAPTER.md`.
- Output: the "Feasibility" section with one row per capability × platform.

## Writing a finding
```markdown
| Statement | Label | Source | Accessed |
|---|---|---|---|
| <App X> offers offline sync on iOS and Android | Verified | <store listing URL> | 2026-12-09 |
| Users complain about <issue> in <App X> reviews | Reported | <listing URL, review section> | 2026-12-09 |
| Most target users own Android devices | Assumption | — | — |
```
