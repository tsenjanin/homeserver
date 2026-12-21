# Introduction

How to set up, run and fix the home server: one box with my Git repositories and files, which only my own devices can reach, over Tailscale.

```mermaid
flowchart LR
    phone["Phone"] & pc["PC"] -- Tailscale --> services
    other["Anyone else"] -. blocked .-x services
    subgraph nas["nas"]
        services["Forgejo<br/>Network drive<br/>SSH and Cockpit"] --> tank[("tank<br/>two copies of everything")]
    end
```

- **Setup:** step-by-step guides, one per machine. Start with the [virtual machine](vm/index.md).
- **Good to know:** which hardware to buy, how the storage behaves, and what each configuration file does.
- **Keeping it running:** [maintenance](maintenance.md), and what to do [when something breaks](troubleshooting.md).
