# Review method

Reference for `/mobile:product-review`.

## Lenses for one feature
Answer from the user's side. Skip a lens only when it cannot apply.

| Lens | Question |
|---|---|
| Job | What is the user trying to get done, and does the feature finish that job? |
| First use | What does a new user see with no data, no account and no permission granted? How many steps to the first useful result? |
| Effort | How many taps, fields and decisions on the main path? Which could be defaulted, remembered or removed? |
| Feedback | Does the user know it worked, is working or failed? Can they undo? |
| Failure | Offline, slow network, wrong input, interrupted, empty: what happens to their data? |
| Clarity | Can a first-time user predict what each label and control does? Is it readable and usable with larger text and a screen reader? |
| Return | Is there a reason to come back, and does the second use get easier? |
| Truth | Does the feature do what the app, README or store listing says? |

## Evidence kinds
The report keeps three kinds apart. This is about how a conclusion was reached; the labels in `shared/evidence-and-verification.md` still apply to each external source.

| Kind | Means | Must carry |
|---|---|---|
| **Data** | Observed: code read, screen seen, analytics or feedback supplied, an external source | `file:line`, screen, file or source ID |
| **Judgement** | A professional conclusion drawn from cited data | The data it rests on |
| **Hypothesis** | Plausible, no supporting data yet | How to test it cheaply |

Store reviews and community posts are Data about **what users say they feel**: label them Reported, describe themes, and give the number of posts read. They are not evidence of how a competitor's product works or how common a problem is; use the listing or official site for that.

An official page seen only as a search excerpt is Reported, marked "search excerpt", until it is opened.

## Counting steps
Count from the app being open: each tap (including focusing a field and dismissing a dialog) and each value typed. Write "8 taps + 5 values". Use the same count for "today" and "proposed".

## Priority
Assign from the first rule that matches, top to bottom.

| Priority | Condition |
|---|---|
| **P0 Critical** | Confirmed by Data, and at least one is true: (a) users cannot complete a core job; (b) the app loses, corrupts or exposes user data; (c) the app shows or promises something that does not exist |
| **P3 Optional** | The user problem is only a Hypothesis, or demand is unknown |
| **P1 High value** | Removes a frequent or first-use obstacle on a core job, or closes a gap that makes users choose a competitor, or delivers something the app promised and users have tried to use |
| **P2 Enhancement** | Makes a working feature nicer, faster or more distinctive |

Applying the rules:
- Reading the code path that causes a problem counts as confirmation; name the platform or library behaviour it relies on.
- The kind that matters is that of the **problem**, not of its effect. "Five required fields" is Data and "users give up" is Judgement, so this is not P3. "Users want a reminder" with nothing behind it is a Hypothesis, so it is.
- A request from a stakeholder, or a competitor having the feature, is not evidence of user demand. Include the idea, rate it by these rules, and say what evidence would raise it.
- One or two user comments show that the problem exists, not how common it is. They are enough for P1 or P2.
- A user mistake that cannot be corrected is P1, not P0 (b).
- A false promise is two proposals: remove or hide it (P0), and build it (its own priority, from its own evidence).

These differ slightly from task priorities (`shared/task-lifecycle.md`: P2 normal, P3 low). When an accepted proposal becomes a task, keep the number for P0-P2. A P3 becomes a task only after its test supports it, with a new priority.

## Rating
Rate each High / Medium / Low, or "Unknown" for a P3 whose value is untested, with the basis in a few words.

| Dimension | Basis to state |
|---|---|
| User Value | Which user problem, and who has it |
| Impact | How often the main path meets it, and what changes (for example 9 steps to 3) |
| Effort | Modules, native config, backend or store review touched; "to confirm by engineering" unless the team estimated it |
| Differentiation | What the compared competitors do instead (source ID) |

Within one priority, order by value and impact against effort. State running costs too: performance, upkeep, consistency with the rest of the app.

## Delight
List only details that attach to a proposal or an existing feature: a moment, what the user notices, and why it fits this app. Give one first-session target: the first useful result, and the steps to reach it.
