# Appointment workflow

Statuses are `requested`, `confirmed`, `rejected`, `cancelled_by_owner`, `cancelled_by_vet`, `completed`, and `no_show`.

| From | Actor | To | Slot effect |
|---|---|---|---|
| available | Owner transaction | requested appointment | available → reserved |
| requested | Linked provider | confirmed | reserved → booked |
| requested | Linked provider | rejected | reserved → available |
| requested / confirmed | Owner, before start | cancelled_by_owner | reserved/booked → available |
| confirmed | Linked provider | cancelled_by_vet | booked → available |
| confirmed | Linked provider, after end | completed / no_show | remains booked as historical slot |

The owner request transaction reads the owner pet, approved provider and slot, then creates an appointment and its linked reminder while reserving the slot. The Firestore transaction retries on concurrent slot writes. A conflict is shown to the owner and the UI refreshes from Firestore. Provider response and eligible cancellation transactions update the appointment and slot together. Terminal states cannot return to requested.

Provider slots are 30 minutes, created on a local half-hour boundary within the next 60 days. Timestamps are stored in UTC and shown in the device timezone. This first version uses the device timezone; clinics/provider and owner in different timezones must confirm the displayed zone before booking. Requests are not confirmed until the provider accepts. Any fee is informational and paid at the clinic; the app does not collect money.
