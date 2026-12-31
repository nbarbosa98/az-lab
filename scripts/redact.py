#!/usr/bin/env python3
"""Filter: copies stdin to stdout with this lab's identifiers replaced.

The repository is public, so plan output must not carry the subscription ID, tenant ID,
email addresses or group member IDs into logs, pull request comments or issues. GitHub masks
secrets in logs only, and only as whole values, so this also covers comments and JSON values.
"""
import os
import re
import sys

GUID = r"[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}"
EMAIL = r"[^\s\"',\[\]{}<>]+@[^\s\"',\[\]{}<>]+"


def replacements(env):
    found = {}
    for value in re.findall(GUID, env.get("TF_VAR_group_members", "")):
        found[value.lower()] = "<member-id>"
    for value in re.findall(EMAIL, env.get("TF_VAR_budget_contact_emails", "")):
        found[value.lower()] = "<email>"
    for name, label in (("ARM_TENANT_ID", "<tenant-id>"), ("ARM_SUBSCRIPTION_ID", "<subscription-id>")):
        value = env.get(name, "").strip()
        if not value:
            # Fail closed: without the value we cannot tell what to hide.
            sys.exit(f"redact.py: {name} is empty. Set the GitHub secrets (docs/setup.md).")
        found[value.lower()] = label
    return found


def main():
    found = replacements(os.environ)
    pattern = re.compile("|".join(re.escape(v) for v in sorted(found, key=len, reverse=True)), re.IGNORECASE)
    for line in sys.stdin:
        sys.stdout.write(pattern.sub(lambda m: found[m.group(0).lower()], line))
        sys.stdout.flush()


if __name__ == "__main__":
    main()
