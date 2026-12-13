# HAUS Architecture

This document summarizes the current Flutter client, Supabase integration, and isolated local Demo Mode.

## Runtime boundaries

<!-- mermaid-checked: no \n, no em-dash/en-dash, no {} in labels, subgraphs are id["label"], arrows are -->|"label"|, all subgraphs closed by end, ids unique -->
```mermaid
flowchart TD
  subgraph ClientLayer["Flutter client"]
    Screens["Auth, profile, plan, home, evidence, history"]
    Controller["HausController"]
    Models["Domain models and calculations"]
    Demo["DemoDataSource"]
  end
  subgraph DataLayer["Application data layer"]
    Repository["HausRepository"]
    LocalState["In-memory demo state"]
  end
  subgraph SupabaseLayer["Supabase services"]
    AuthService["Supabase Auth"]
    PostgrestService["PostgREST with RLS"]
    RpcService["Authenticated RPCs"]
    StorageService["Private Storage"]
    RealtimeService["Realtime"]
    PostgresDb[("PostgreSQL")]
  end
  Screens -->|"user actions"| Controller
  Controller -->|"uses"| Models
  Controller -->|"authenticated access"| Repository
  Controller -->|"demo access"| Demo
  Demo -->|"updates"| LocalState
  Repository -->|"session"| AuthService
  Repository -->|"reads"| PostgrestService
  Repository -->|"writes"| RpcService
  Repository -->|"media"| StorageService
  Repository -->|"updates"| RealtimeService
  PostgrestService -->|"queries"| PostgresDb
  RpcService -->|"transactions"| PostgresDb
```

## Authentication flow

<!-- mermaid-checked: no \n, no em-dash/en-dash, no {} in labels, subgraphs are id["label"], arrows are -->|"label"|, all subgraphs closed by end, ids unique -->
```mermaid
flowchart LR
  AuthScreen["AuthScreen"] -->|"credentials"| ControllerAuth["HausController"]
  ControllerAuth -->|"session request"| SupabaseAuth["Supabase Auth"]
  SupabaseAuth -->|"session or error"| ControllerAuth
  ControllerAuth -->|"stage"| NextStage["Profile, plan, or home"]
```

## Hydration recording flow

<!-- mermaid-checked: no \n, no em-dash/en-dash, no {} in labels, subgraphs are id["label"], arrows are -->|"label"|, all subgraphs closed by end, ids unique -->
```mermaid
flowchart LR
  Reminder["Pending reminder"] -->|"select"| Evidence["EvidenceScreen"]
  Evidence -->|"capture and validate"| Upload["Private Storage upload"]
  Upload -->|"owner path"| Complete["Completion RPC"]
  Complete -->|"atomic completion"| Intake["Water intake and evidence"]
  Intake -->|"refresh"| Progress["Dashboard and history"]
```

## Demo mode architecture

<!-- mermaid-checked: no \n, no em-dash/en-dash, no {} in labels, subgraphs are id["label"], arrows are -->|"label"|, all subgraphs closed by end, ids unique -->
```mermaid
flowchart LR
  AuthLanding["AuthScreen"] -->|"Explore Demo"| DemoController["HausController"]
  DemoController -->|"local source"| DemoSource["DemoDataSource"]
  DemoSource -->|"synthetic state"| DemoState["Profile, plan, history, streak"]
  DemoState -->|"shared screens"| DemoScreens["Home, plan, history, profile"]
  DemoController -.->|"never calls"| ProductionBackend["Supabase and native services"]
```

## Design decisions

- The existing controller/repository structure is retained; no full rewrite was introduced.
- Demo data is isolated behind a local source while reusing domain models and screens.
- Server RPCs remain authoritative for authenticated transactions and streaks.
- Platform-specific capabilities are guarded and documented instead of presented as equivalent Web behavior.

See [CODE_STRUCTURE.md](CODE_STRUCTURE.md), [BACKEND_ARCHITECTURE.md](BACKEND_ARCHITECTURE.md), and [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).
