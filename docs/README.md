# Documentation conventions

These rules apply to every page under `docs/` and every record under `runs/`.

## Structure

- [azure/](azure/README.md): Azure.
- [m365/](m365/README.md): Microsoft 365, one folder per platform.
- [../runs/](../runs/README.md): run records.

## Overall design pages

- Each platform has one `overall-design.md`.
- It holds exactly one current Mermaid overall design.
- Update that diagram in place. Never append a second version or keep old ones on the page.
  History lives in git and in the run records.
- A page may also hold one clearly labelled "Target" diagram for a design that is not built yet.
- Component pages (for example `landing-zone.md`) may add detail diagrams.

## Every page

- Ends with a "Last changed by run" line that links to the run record that last changed it.
- States its status: "Not built yet", "Defined in code, deployment state not verified", or
  "Built, verified by run".
- Describes only what a run has defined or verified. Do not invent objects.

## How docs change

- Docs change only by pull request from a run.
- One run opens one pull request. It updates the affected pages and adds one run record.
- The pull request follows [the template](../.github/pull_request_template.md).

## Never include

- Personal data: names, UPNs, email addresses.
- Tenant IDs or subscription IDs.
- Object GUIDs of people.
- IP addresses of real endpoints.
- Any secret, key or token.

Use placeholders instead: `<tenant>`, `<subscription>`, `<user>`, `<ip-address>`.
Refer to people by role only.

## File names

- Kebab-case, lower case, `.md`: `overall-design.md`, `landing-zone.md`.
- Run records: `YYYY-MM-DD-<run-id>.md`.

## Mermaid

Diagrams must render on GitHub.

- Use `flowchart` or `sequenceDiagram`.
- No HTML in labels (no `<br/>`, no tags).
- Quote labels that hold special characters: `node["Resource group: rg-example"]`.
- Do not use `end` or other reserved words as node IDs.
- Keep diagrams modest in size. Move detail to a component page.

## Style

- Short, plain, professional.
- No em-dashes.
