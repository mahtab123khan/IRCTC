# IRCTC Mega Production v5

This is an IRCTC-style functional MySQL 8.x project schema. It is not IRCTC's proprietary database schema.

## Files
- `irctc_mega_production_v5.sql` - complete upgraded SQL script.

## What was added
- Train ticketing hardening: booking holds, journey instances, per-journey seat inventory, current booking windows, No-Seat-Booking support.
- Security/RBAC: roles, permissions, staff assignments, consents, password history, trusted factors, idempotency keys, rate-limit events.
- Station services: amenities, retiring rooms, lounges.
- Fare engine: fare rules, seasons, dynamic pricing, fare quotes and campaigns.
- Bus booking: operators, routes, services, seats, bookings and passengers.
- Flight booking: airlines, airports, flights, fares, bookings and passengers.
- Ferry booking: operators, routes, services and bookings.
- E-catering: delivery tracking, station slots and ratings.
- Hotels: daily room inventory and booking guests.
- Tourism/Bharat Gaurav-style operations: package services, tour passengers and payments.
- Parcel production: parcel items and status events.
- Digital travel documents and QR verification.
- Customer communications: announcements and saved-search alerts.
- Complaints/disputes and escalation.
- Finance: ledger accounts, ledger entries, tax rates and service settlements.
- Operations: incidents and passenger reaccommodation.
- Feature flags and admin action approvals.
- Production views, procedures, triggers, indexes and seed configuration.
- Loyalty, points and referral modules.

## Important
The script keeps the existing academic/demo schema and extends it. For a real deployment, application code must still provide authentication, authorization enforcement, payment gateway integration, OTP delivery, SMS/email/push providers, encryption/key management, backups, monitoring, secrets management, and transactional concurrency controls.
