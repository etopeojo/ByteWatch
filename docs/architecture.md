# ByteWatch architecture

```
MenuBar / Today / History UI
            │
            ▼
      TrafficMonitor
       │         │
       ▼         ▼
 InterfaceCounter   NettopSampler
       │         │
       └────┬────┘
            ▼
        UsageStore (SQLite)
```

## Sampling

- Interval: ~3 seconds
- Interface deltas feed `interface_day_usage`
- Process deltas feed `app_day_usage`
- Process identity is normalized (helpers coalesced where useful)

## Storage

- WAL SQLite in Application Support
- Primary keys: `(day_key, process_key)` and `day_key`

## Launch at Login

Uses `SMAppService.mainApp`. Default preference is enabled after first-run confirmation.
