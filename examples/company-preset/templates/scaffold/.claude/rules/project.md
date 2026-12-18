# {{PROJECT_NAME}} — project rules (Example Co standard)

<!-- From the Example Co preset. This copy belongs to the project: edit it freely. Precedence: these rules may add or tighten framework rules, never remove a gate, safety rule or evidence requirement. -->

## Context
- Apps are built by Example Co mobile teams; the backend is owned by the platform team (API changes go through their review).

## Rules

### Specs
- Every acceptance criterion that involves a screen names its Maestro flow file.

### Tasks
- No task larger than one day; split it.

### Code
- No new third-party SDK without a security review by `mobile:security-reviewer`.

### Tests
- Every UI acceptance criterion has a Maestro flow in `e2e/` that passes on one iOS and one Android device or simulator.

### Review
- Changes to authentication or payments need a second human reviewer before merge.

### Release
- Staged rollout starts at 5% and holds 48 hours before going higher.

### Documentation
- Session handoffs list the devices used for testing.
