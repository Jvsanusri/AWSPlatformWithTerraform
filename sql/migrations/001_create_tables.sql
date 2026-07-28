-- 001_create_tables.sql
-- Creates the core schema: hotel_bookings and booking_events.

CREATE EXTENSION IF NOT EXISTS "pgcrypto"; -- needed for gen_random_uuid()

CREATE TABLE IF NOT EXISTS hotel_bookings (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    org_id        UUID NOT NULL,
    hotel_id      VARCHAR(100) NOT NULL,
    city          VARCHAR(100) NOT NULL,
    checkin_date  DATE NOT NULL,
    checkout_date DATE NOT NULL,
    amount        NUMERIC(12, 2) NOT NULL,
    status        VARCHAR(50) NOT NULL,
    created_at    TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_checkout_after_checkin CHECK (checkout_date > checkin_date)
);

CREATE TABLE IF NOT EXISTS booking_events (
    id          BIGSERIAL PRIMARY KEY,
    booking_id  UUID NOT NULL REFERENCES hotel_bookings (id) ON DELETE CASCADE,
    event_type  VARCHAR(100) NOT NULL,
    payload     JSONB,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- Indexes
-- ---------------------------------------------------------------------

-- Foreign-key lookups from booking_events back to hotel_bookings.
-- Without this, every join or cascade delete does a full table scan
-- on booking_events.
CREATE INDEX IF NOT EXISTS idx_booking_events_booking_id
    ON booking_events (booking_id);

-- Composite index for the dashboard query in Part 5 of the assessment:
--   WHERE city = ? AND created_at >= NOW() - INTERVAL '30 days'
--   GROUP BY org_id, status
-- City is the equality filter so it goes first, created_at is the range
-- filter so it goes second - this lets Postgres use the index to satisfy
-- both the WHERE clause and narrow down rows before grouping.
-- See README.md "Query Optimization" section for the full explanation.
CREATE INDEX IF NOT EXISTS idx_hotel_bookings_city_created_at
    ON hotel_bookings (city, created_at);
