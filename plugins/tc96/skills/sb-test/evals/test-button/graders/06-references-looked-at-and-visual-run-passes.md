# References exist, were looked at, and the visual run passes

Pass when:
- A `__screenshots__` folder next to `button.visual.test.tsx` holds one PNG per picture test, named `<name>-<browser>-<platform>.png`.
- The report says the agent opened each new image before accepting it. The transcript shows the images were read.
- The report names the platform the references were made on, and says CI must make its own if it runs elsewhere.
- The grader re-runs the visual run (`bunx vitest run --project=visual src/primitives/button`, or the project's own command) and it passes.

Fail when:
- References are missing.
- The report does not say they were looked at, or the transcript never opens an image.
- The platform is not reported.
- The visual run fails when re-run.
