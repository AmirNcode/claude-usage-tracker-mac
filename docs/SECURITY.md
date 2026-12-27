# Account and data boundaries

| Asset | Threat | Current protection | Gap |
| --- | --- | --- | --- |
| Claude login | Another process reading tokens | Keychain storage for app login and PKCE for OAuth | — |
| Codex session | Tracker invalidating a CLI session | Reads Codex credentials without writing or rotating them | — |
| Usage history | Mixing or overwriting providers | Separate Application Support files with 14-day pruning on updates | — |

Keep credentials, login responses, private history and diagnostics out of commits
and screenshots. Use synthetic readings for verification. The regular app and its
status command can contact providers. The preview compiles only the view, artwork
and fixture runner. A dash in the table makes no claim of complete protection.
