-- ============================================================================
-- IRCTC MEGA COMPLETE v4
-- MySQL 8.x | Standalone academic/project database
-- NOTE: This is an IRCTC-style functional model, not IRCTC's proprietary schema.
-- ============================================================================

DROP DATABASE IF EXISTS irctc_mega_production_v5;
CREATE DATABASE irctc_mega_production_v5 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE irctc_mega_production_v5;

SET FOREIGN_KEY_CHECKS=0;

-- ============================================================================
-- 01. MASTER / LOCATION
-- ============================================================================

CREATE TABLE states (
    state_id INT AUTO_INCREMENT PRIMARY KEY,
    state_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE railway_zones (
    zone_id INT AUTO_INCREMENT PRIMARY KEY,
    zone_code VARCHAR(20) NOT NULL UNIQUE,
    zone_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE stations (
    station_id INT AUTO_INCREMENT PRIMARY KEY,
    station_code VARCHAR(10) NOT NULL UNIQUE,
    station_name VARCHAR(120) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state_id INT NOT NULL,
    zone_id INT,
    latitude DECIMAL(10,7),
    longitude DECIMAL(10,7),
    is_junction BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (state_id) REFERENCES states(state_id),
    FOREIGN KEY (zone_id) REFERENCES railway_zones(zone_id)
);

CREATE TABLE station_platforms (
    platform_id INT AUTO_INCREMENT PRIMARY KEY,
    station_id INT NOT NULL,
    platform_number VARCHAR(10) NOT NULL,
    platform_name VARCHAR(50),
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (station_id) REFERENCES stations(station_id),
    UNIQUE(station_id, platform_number)
);

-- ============================================================================
-- 02. USERS / SECURITY / PROFILE
-- ============================================================================

CREATE TABLE users (
    user_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    gender ENUM('M','F','O') NOT NULL,
    date_of_birth DATE NOT NULL,
    preferred_language VARCHAR(20) DEFAULT 'en',
    account_status ENUM('ACTIVE','LOCKED','SUSPENDED','DELETED') DEFAULT 'ACTIVE',
    email_verified BOOLEAN DEFAULT FALSE,
    phone_verified BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

CREATE TABLE user_addresses (
    address_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    address_type ENUM('HOME','OFFICE','OTHER') DEFAULT 'HOME',
    address_line1 VARCHAR(200) NOT NULL,
    address_line2 VARCHAR(200),
    city VARCHAR(100) NOT NULL,
    state_id INT,
    postal_code VARCHAR(15),
    country VARCHAR(60) DEFAULT 'India',
    is_default BOOLEAN DEFAULT FALSE,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY(state_id) REFERENCES states(state_id)
);

CREATE TABLE user_kyc (
    kyc_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    id_type ENUM('AADHAAR','PAN','PASSPORT','VOTER_ID','DRIVING_LICENSE') NOT NULL,
    id_number VARCHAR(60) NOT NULL,
    verification_status ENUM('PENDING','VERIFIED','REJECTED') DEFAULT 'PENDING',
    verified_at DATETIME,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE user_devices (
    device_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    device_token VARCHAR(255),
    device_type ENUM('WEB','ANDROID','IOS','OTHER') NOT NULL,
    device_name VARCHAR(120),
    last_seen_at DATETIME,
    is_trusted BOOLEAN DEFAULT FALSE,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE user_sessions (
    session_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    session_token_hash VARCHAR(255) NOT NULL UNIQUE,
    ip_address VARCHAR(45),
    user_agent VARCHAR(500),
    login_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    logout_at DATETIME,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE login_attempts (
    attempt_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT,
    login_identifier VARCHAR(150),
    ip_address VARCHAR(45),
    attempt_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    was_successful BOOLEAN DEFAULT FALSE,
    failure_reason VARCHAR(255),
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE SET NULL
);

CREATE TABLE otp_requests (
    otp_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT,
    purpose ENUM('REGISTRATION','LOGIN','PASSWORD_RESET','PHONE_CHANGE','EMAIL_CHANGE') NOT NULL,
    otp_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME NOT NULL,
    verified_at DATETIME,
    attempts INT DEFAULT 0,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE passenger_master (
    passenger_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    passenger_name VARCHAR(120) NOT NULL,
    date_of_birth DATE,
    age_at_creation INT,
    gender ENUM('M','F','O') NOT NULL,
    id_type ENUM('AADHAAR','PAN','PASSPORT','VOTER_ID','DRIVING_LICENSE','NONE') DEFAULT 'NONE',
    id_number VARCHAR(60),
    nationality VARCHAR(60) DEFAULT 'Indian',
    berth_preference ENUM('LOWER','MIDDLE','UPPER','SIDE_LOWER','SIDE_UPPER','NO_PREFERENCE') DEFAULT 'NO_PREFERENCE',
    coach_preference VARCHAR(10),
    food_preference ENUM('VEG','NON_VEG','JAIN','NONE') DEFAULT 'NONE',
    is_saved BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- ============================================================================
-- 03. TRAIN MASTER / ROUTES / DAYS
-- ============================================================================

CREATE TABLE train_types (
    train_type_id INT AUTO_INCREMENT PRIMARY KEY,
    type_code VARCHAR(20) UNIQUE NOT NULL,
    type_name VARCHAR(80) NOT NULL,
    priority_level INT NOT NULL
);

CREATE TABLE trains (
    train_id INT AUTO_INCREMENT PRIMARY KEY,
    train_number VARCHAR(10) NOT NULL UNIQUE,
    train_name VARCHAR(150) NOT NULL,
    train_type_id INT NOT NULL,
    source_station_id INT NOT NULL,
    destination_station_id INT NOT NULL,
    total_distance_km INT NOT NULL,
    average_speed_kmph INT,
    service_status ENUM('ACTIVE','SUSPENDED','CANCELLED') DEFAULT 'ACTIVE',
    pantry_available BOOLEAN DEFAULT FALSE,
    onboard_wifi BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(train_type_id) REFERENCES train_types(train_type_id),
    FOREIGN KEY(source_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(destination_station_id) REFERENCES stations(station_id)
);

CREATE TABLE train_running_days (
    train_day_id INT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    day_of_week ENUM('MON','TUE','WED','THU','FRI','SAT','SUN') NOT NULL,
    FOREIGN KEY(train_id) REFERENCES trains(train_id) ON DELETE CASCADE,
    UNIQUE(train_id, day_of_week)
);

CREATE TABLE train_routes (
    route_id INT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    station_id INT NOT NULL,
    stop_number INT NOT NULL,
    arrival_time TIME,
    departure_time TIME,
    distance_from_source_km INT NOT NULL,
    halt_minutes INT DEFAULT 0,
    platform_number VARCHAR(10),
    is_boarding_allowed BOOLEAN DEFAULT TRUE,
    is_alighting_allowed BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(train_id) REFERENCES trains(train_id) ON DELETE CASCADE,
    FOREIGN KEY(station_id) REFERENCES stations(station_id),
    UNIQUE(train_id, stop_number)
);

CREATE TABLE train_service_exceptions (
    exception_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    journey_date DATE NOT NULL,
    exception_type ENUM('CANCELLED','RESCHEDULED','DIVERTED','SHORT_ORIGIN','SHORT_TERMINATION','SPECIAL_RUN') NOT NULL,
    old_source_station_id INT,
    new_source_station_id INT,
    old_destination_station_id INT,
    new_destination_station_id INT,
    new_departure_datetime DATETIME,
    reason VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(old_source_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(new_source_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(old_destination_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(new_destination_station_id) REFERENCES stations(station_id)
);

CREATE TABLE route_diversions (
    diversion_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    journey_date DATE NOT NULL,
    affected_station_id INT,
    replacement_station_id INT,
    reason VARCHAR(500),
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(affected_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(replacement_station_id) REFERENCES stations(station_id)
);

-- ============================================================================
-- 04. CLASSES / COACHES / SEATS
-- ============================================================================

CREATE TABLE classes (
    class_id INT AUTO_INCREMENT PRIMARY KEY,
    class_code VARCHAR(10) NOT NULL UNIQUE,
    class_name VARCHAR(80) NOT NULL,
    fare_per_km DECIMAL(8,2) NOT NULL,
    has_ac BOOLEAN DEFAULT FALSE,
    berths_per_coach INT NOT NULL,
    max_passengers_per_booking INT DEFAULT 6
);

CREATE TABLE train_classes (
    train_class_id INT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    total_seats INT NOT NULL,
    auto_upgrade_allowed BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(train_id) REFERENCES trains(train_id) ON DELETE CASCADE,
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    UNIQUE(train_id,class_id)
);

CREATE TABLE coach_types (
    coach_type_id INT AUTO_INCREMENT PRIMARY KEY,
    coach_code VARCHAR(20) UNIQUE NOT NULL,
    coach_name VARCHAR(80) NOT NULL,
    description VARCHAR(255)
);

CREATE TABLE train_coaches (
    coach_id INT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    coach_type_id INT,
    coach_number VARCHAR(10) NOT NULL,
    position_order INT NOT NULL,
    total_berths INT NOT NULL,
    is_ladies_coach BOOLEAN DEFAULT FALSE,
    is_divyang_coach BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(train_id) REFERENCES trains(train_id) ON DELETE CASCADE,
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    FOREIGN KEY(coach_type_id) REFERENCES coach_types(coach_type_id),
    UNIQUE(train_id,coach_number)
);

CREATE TABLE seats (
    seat_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    coach_id INT NOT NULL,
    seat_number INT NOT NULL,
    berth_type ENUM('LOWER','MIDDLE','UPPER','SIDE_LOWER','SIDE_UPPER','CHAIR') NOT NULL,
    is_rac_seat BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(coach_id) REFERENCES train_coaches(coach_id) ON DELETE CASCADE,
    UNIQUE(coach_id,seat_number)
);

CREATE TABLE seat_blocks (
    seat_block_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    seat_id BIGINT NOT NULL,
    journey_date DATE NOT NULL,
    reason ENUM('MAINTENANCE','VIP','STAFF','DAMAGED','OPERATIONAL') NOT NULL,
    blocked_by BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(seat_id) REFERENCES seats(seat_id) ON DELETE CASCADE
);

-- ============================================================================
-- 05. QUOTA / CONCESSION / FARE
-- ============================================================================

CREATE TABLE quota_types (
    quota_id INT AUTO_INCREMENT PRIMARY KEY,
    quota_code VARCHAR(20) UNIQUE NOT NULL,
    quota_name VARCHAR(100) NOT NULL,
    priority_order INT NOT NULL,
    requires_document BOOLEAN DEFAULT FALSE
);

CREATE TABLE train_class_quotas (
    train_class_quota_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_class_id INT NOT NULL,
    quota_id INT NOT NULL,
    quota_seats INT NOT NULL,
    FOREIGN KEY(train_class_id) REFERENCES train_classes(train_class_id) ON DELETE CASCADE,
    FOREIGN KEY(quota_id) REFERENCES quota_types(quota_id),
    UNIQUE(train_class_id,quota_id)
);

CREATE TABLE concession_types (
    concession_id INT AUTO_INCREMENT PRIMARY KEY,
    concession_code VARCHAR(30) UNIQUE NOT NULL,
    concession_name VARCHAR(100) NOT NULL,
    discount_percent DECIMAL(5,2) NOT NULL,
    min_age INT,
    max_age INT,
    gender_restriction ENUM('ANY','M','F') DEFAULT 'ANY',
    requires_document BOOLEAN DEFAULT FALSE
);

CREATE TABLE fare_components (
    fare_component_id INT AUTO_INCREMENT PRIMARY KEY,
    component_code VARCHAR(30) UNIQUE NOT NULL,
    component_name VARCHAR(100) NOT NULL,
    calculation_type ENUM('PERCENT','FIXED') NOT NULL,
    value DECIMAL(10,2) NOT NULL,
    is_refundable BOOLEAN DEFAULT TRUE
);

CREATE TABLE tatkal_rules (
    tatkal_rule_id INT AUTO_INCREMENT PRIMARY KEY,
    class_id INT NOT NULL,
    booking_open_hour INT NOT NULL,
    booking_open_minute INT NOT NULL,
    markup_percent DECIMAL(6,2) NOT NULL,
    FOREIGN KEY(class_id) REFERENCES classes(class_id)
);

CREATE TABLE premium_tatkal_rules (
    premium_rule_id INT AUTO_INCREMENT PRIMARY KEY,
    class_id INT NOT NULL,
    dynamic_pricing BOOLEAN DEFAULT TRUE,
    min_markup_percent DECIMAL(6,2) NOT NULL,
    max_markup_percent DECIMAL(6,2) NOT NULL,
    FOREIGN KEY(class_id) REFERENCES classes(class_id)
);

-- ============================================================================
-- 06. BOOKING / PASSENGERS / ALLOCATION / RAC / WL
-- ============================================================================

CREATE TABLE bookings (
    pnr BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    quota_id INT NOT NULL,
    source_station_id INT NOT NULL,
    destination_station_id INT NOT NULL,
    boarding_station_id INT NOT NULL,
    journey_date DATE NOT NULL,
    booking_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    agent_id BIGINT,
    booking_channel ENUM('WEB','ANDROID','IOS','COUNTER','AGENT','API') DEFAULT 'WEB',
    total_passengers INT NOT NULL,
    base_fare DECIMAL(12,2) NOT NULL DEFAULT 0,
    taxes DECIMAL(12,2) NOT NULL DEFAULT 0,
    convenience_fee DECIMAL(12,2) NOT NULL DEFAULT 0,
    insurance_fee DECIMAL(12,2) NOT NULL DEFAULT 0,
    discount_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
    total_fare DECIMAL(12,2) NOT NULL,
    booking_status ENUM('PAYMENT_PENDING','CONFIRMED','RAC','WAITLISTED','PARTIALLY_CONFIRMED','CANCELLED','FAILED','EXPIRED') DEFAULT 'PAYMENT_PENDING',
    chart_prepared BOOLEAN DEFAULT FALSE,
    is_tatkal BOOLEAN DEFAULT FALSE,
    is_premium_tatkal BOOLEAN DEFAULT FALSE,
    auto_upgrade_requested BOOLEAN DEFAULT FALSE,
    contact_email VARCHAR(150),
    contact_phone VARCHAR(20),
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    FOREIGN KEY(quota_id) REFERENCES quota_types(quota_id),
    FOREIGN KEY(source_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(destination_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(boarding_station_id) REFERENCES stations(station_id)
);

CREATE TABLE booking_passengers (
    booking_passenger_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    passenger_master_id BIGINT,
    passenger_name VARCHAR(120) NOT NULL,
    date_of_birth DATE,
    age INT NOT NULL,
    gender ENUM('M','F','O') NOT NULL,
    berth_preference ENUM('LOWER','MIDDLE','UPPER','SIDE_LOWER','SIDE_UPPER','NO_PREFERENCE') DEFAULT 'NO_PREFERENCE',
    coach_preference VARCHAR(10),
    concession_id INT,
    concession_amount DECIMAL(10,2) DEFAULT 0,
    status ENUM('CONFIRMED','RAC','WAITLISTED','CANCELLED','NO_SHOW') DEFAULT 'WAITLISTED',
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE,
    FOREIGN KEY(passenger_master_id) REFERENCES passenger_master(passenger_id) ON DELETE SET NULL,
    FOREIGN KEY(concession_id) REFERENCES concession_types(concession_id)
);

CREATE TABLE seat_allocations (
    allocation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    booking_passenger_id BIGINT NOT NULL,
    seat_id BIGINT,
    journey_date DATE NOT NULL,
    allocation_status ENUM('CONFIRMED','RAC','RELEASED','CANCELLED') NOT NULL,
    allocated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    released_at DATETIME,
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id) ON DELETE CASCADE,
    FOREIGN KEY(seat_id) REFERENCES seats(seat_id)
);

CREATE TABLE rac_pools (
    rac_pool_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    journey_date DATE NOT NULL,
    rac_capacity INT NOT NULL,
    slots_used INT DEFAULT 0,
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    UNIQUE(train_id,class_id,journey_date)
);

CREATE TABLE rac_allocations (
    rac_allocation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    booking_passenger_id BIGINT NOT NULL,
    seat_id BIGINT NOT NULL,
    slot_number INT NOT NULL,
    journey_date DATE NOT NULL,
    status ENUM('ACTIVE','RELEASED','CONVERTED') DEFAULT 'ACTIVE',
    allocated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id) ON DELETE CASCADE,
    FOREIGN KEY(seat_id) REFERENCES seats(seat_id),
    UNIQUE(seat_id,journey_date,slot_number)
);

CREATE TABLE waitlists (
    waitlist_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    booking_passenger_id BIGINT NOT NULL,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    journey_date DATE NOT NULL,
    waitlist_type ENUM('GNWL','RLWL','PQWL','RLGN','RQWL','TQWL') NOT NULL,
    waitlist_number INT NOT NULL,
    current_status ENUM('ACTIVE','PROMOTED','CANCELLED') DEFAULT 'ACTIVE',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE,
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id) ON DELETE CASCADE,
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    UNIQUE(train_id,class_id,journey_date,waitlist_type,waitlist_number)
);

CREATE TABLE booking_status_history (
    history_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    old_status VARCHAR(40),
    new_status VARCHAR(40) NOT NULL,
    reason VARCHAR(500),
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE
);

CREATE TABLE booking_upgrades (
    upgrade_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    booking_passenger_id BIGINT NOT NULL,
    from_class_id INT NOT NULL,
    to_class_id INT NOT NULL,
    old_seat_id BIGINT,
    new_seat_id BIGINT,
    upgrade_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    reason ENUM('AUTO_UPGRADE','PAID_UPGRADE','OPERATIONAL') NOT NULL,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id),
    FOREIGN KEY(from_class_id) REFERENCES classes(class_id),
    FOREIGN KEY(to_class_id) REFERENCES classes(class_id),
    FOREIGN KEY(old_seat_id) REFERENCES seats(seat_id),
    FOREIGN KEY(new_seat_id) REFERENCES seats(seat_id)
);

CREATE TABLE boarding_point_changes (
    change_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    old_station_id INT NOT NULL,
    new_station_id INT NOT NULL,
    changed_by_user_id BIGINT,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    reason VARCHAR(255),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE,
    FOREIGN KEY(old_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(new_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(changed_by_user_id) REFERENCES users(user_id) ON DELETE SET NULL
);

-- ============================================================================
-- 07. AGENTS / PAYMENT / WALLET / REFUND / INVOICE
-- ============================================================================

CREATE TABLE agents (
    agent_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    agent_code VARCHAR(30) UNIQUE NOT NULL,
    agent_name VARCHAR(120) NOT NULL,
    agent_type ENUM('COUNTER','AGENT','ONLINE') NOT NULL,
    commission_percent DECIMAL(6,2) DEFAULT 0,
    status ENUM('ACTIVE','SUSPENDED') DEFAULT 'ACTIVE'
);

ALTER TABLE bookings ADD CONSTRAINT fk_booking_agent FOREIGN KEY(agent_id) REFERENCES agents(agent_id);

CREATE TABLE payment_gateways (
    gateway_id INT AUTO_INCREMENT PRIMARY KEY,
    gateway_code VARCHAR(40) UNIQUE NOT NULL,
    gateway_name VARCHAR(100) NOT NULL,
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE payments (
    payment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    gateway_id INT,
    payment_reference VARCHAR(100) UNIQUE,
    gateway_reference VARCHAR(150),
    amount DECIMAL(12,2) NOT NULL,
    payment_mode ENUM('UPI','CARD','NETBANKING','WALLET','CASH','BANK_TRANSFER') NOT NULL,
    payment_status ENUM('INITIATED','PENDING','SUCCESS','FAILED','EXPIRED','REFUNDED','PARTIALLY_REFUNDED') DEFAULT 'INITIATED',
    initiated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME,
    failure_reason VARCHAR(500),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE,
    FOREIGN KEY(gateway_id) REFERENCES payment_gateways(gateway_id)
);

CREATE TABLE payment_attempts (
    attempt_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    payment_id BIGINT NOT NULL,
    attempt_number INT NOT NULL,
    request_reference VARCHAR(120),
    response_code VARCHAR(50),
    response_message VARCHAR(500),
    status ENUM('SUCCESS','FAILED','PENDING') NOT NULL,
    attempted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(payment_id) REFERENCES payments(payment_id) ON DELETE CASCADE
);

CREATE TABLE wallets (
    wallet_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    balance DECIMAL(14,2) DEFAULT 0,
    status ENUM('ACTIVE','BLOCKED') DEFAULT 'ACTIVE',
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE wallet_transactions (
    wallet_transaction_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    wallet_id BIGINT NOT NULL,
    transaction_type ENUM('CREDIT','DEBIT','REFUND','REVERSAL') NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    reference_type VARCHAR(50),
    reference_id VARCHAR(100),
    balance_after DECIMAL(14,2) NOT NULL,
    transaction_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(wallet_id) REFERENCES wallets(wallet_id) ON DELETE CASCADE
);

CREATE TABLE refund_policies (
    refund_policy_id INT AUTO_INCREMENT PRIMARY KEY,
    min_hours_before_departure INT NOT NULL,
    max_hours_before_departure INT,
    refund_percent DECIMAL(6,2) NOT NULL,
    cancellation_charge_percent DECIMAL(6,2) DEFAULT 0,
    applicable_status ENUM('CONFIRMED','RAC','WAITLISTED','ALL') DEFAULT 'ALL'
);

CREATE TABLE refunds (
    refund_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    payment_id BIGINT,
    refund_reference VARCHAR(120) UNIQUE,
    refund_amount DECIMAL(12,2) NOT NULL,
    refund_status ENUM('INITIATED','PROCESSING','SUCCESS','FAILED') DEFAULT 'INITIATED',
    refund_method ENUM('ORIGINAL_PAYMENT','WALLET','BANK') DEFAULT 'ORIGINAL_PAYMENT',
    initiated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME,
    reason VARCHAR(500),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(payment_id) REFERENCES payments(payment_id)
);

CREATE TABLE cancellations (
    cancellation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    cancelled_by_user_id BIGINT,
    cancellation_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    refund_percent DECIMAL(6,2),
    refund_amount DECIMAL(12,2),
    cancellation_charge DECIMAL(12,2),
    reason VARCHAR(500),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(cancelled_by_user_id) REFERENCES users(user_id) ON DELETE SET NULL
);

CREATE TABLE invoices (
    invoice_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL UNIQUE,
    invoice_number VARCHAR(80) NOT NULL UNIQUE,
    subtotal DECIMAL(12,2) NOT NULL,
    tax_amount DECIMAL(12,2) DEFAULT 0,
    discount_amount DECIMAL(12,2) DEFAULT 0,
    total_amount DECIMAL(12,2) NOT NULL,
    issued_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr)
);

CREATE TABLE invoice_items (
    invoice_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    invoice_id BIGINT NOT NULL,
    item_type ENUM('FARE','TAX','CONVENIENCE','INSURANCE','CATERING','HOTEL','OTHER') NOT NULL,
    description VARCHAR(255) NOT NULL,
    quantity INT DEFAULT 1,
    unit_price DECIMAL(12,2) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    FOREIGN KEY(invoice_id) REFERENCES invoices(invoice_id) ON DELETE CASCADE
);

-- ============================================================================
-- 08. CHART / TTE / ONBOARD
-- ============================================================================

CREATE TABLE chart_preparations (
    chart_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    journey_date DATE NOT NULL,
    chart_type ENUM('FIRST','FINAL','SUPPLEMENTARY') NOT NULL,
    prepared_at DATETIME,
    prepared_by BIGINT,
    status ENUM('PENDING','PREPARED','LOCKED') DEFAULT 'PENDING',
    FOREIGN KEY(train_id) REFERENCES trains(train_id)
);

CREATE TABLE chart_passengers (
    chart_passenger_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    chart_id BIGINT NOT NULL,
    pnr BIGINT NOT NULL,
    booking_passenger_id BIGINT NOT NULL,
    coach_id INT,
    seat_id BIGINT,
    final_status ENUM('CONFIRMED','RAC','WAITLISTED','CANCELLED','NO_SHOW') NOT NULL,
    FOREIGN KEY(chart_id) REFERENCES chart_preparations(chart_id) ON DELETE CASCADE,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id),
    FOREIGN KEY(coach_id) REFERENCES train_coaches(coach_id),
    FOREIGN KEY(seat_id) REFERENCES seats(seat_id)
);

CREATE TABLE staff_users (
    staff_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    employee_code VARCHAR(40) UNIQUE NOT NULL,
    staff_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) UNIQUE,
    phone VARCHAR(20),
    role ENUM('SUPER_ADMIN','ADMIN','STATION_MASTER','TTE','FINANCE','SUPPORT','OPERATIONS','CATERING') NOT NULL,
    station_id INT,
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE tte_devices (
    device_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    staff_id BIGINT NOT NULL,
    device_serial VARCHAR(100) UNIQUE NOT NULL,
    issued_at DATETIME,
    last_sync_at DATETIME,
    status ENUM('ACTIVE','BLOCKED') DEFAULT 'ACTIVE',
    FOREIGN KEY(staff_id) REFERENCES staff_users(staff_id)
);

CREATE TABLE onboard_verifications (
    verification_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    booking_passenger_id BIGINT NOT NULL,
    tte_staff_id BIGINT,
    verification_method ENUM('PNR','QR','ID','MANUAL') NOT NULL,
    verification_status ENUM('VERIFIED','MISMATCH','NO_SHOW','PENDING') NOT NULL,
    verified_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    remarks VARCHAR(500),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id),
    FOREIGN KEY(tte_staff_id) REFERENCES staff_users(staff_id)
);

CREATE TABLE excess_fare_tickets (
    eft_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT,
    passenger_name VARCHAR(120) NOT NULL,
    tte_staff_id BIGINT,
    reason ENUM('WITHOUT_TICKET','WRONG_CLASS','WRONG_TRAIN','UPGRADE','PENALTY','OTHER') NOT NULL,
    base_amount DECIMAL(12,2) DEFAULT 0,
    penalty_amount DECIMAL(12,2) DEFAULT 0,
    total_amount DECIMAL(12,2) NOT NULL,
    payment_status ENUM('PENDING','PAID','WAIVED') DEFAULT 'PENDING',
    issued_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL,
    FOREIGN KEY(tte_staff_id) REFERENCES staff_users(staff_id)
);

CREATE TABLE no_show_records (
    no_show_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    booking_passenger_id BIGINT NOT NULL,
    marked_by BIGINT,
    marked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    reason VARCHAR(500),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id),
    FOREIGN KEY(marked_by) REFERENCES staff_users(staff_id)
);

-- ============================================================================
-- 09. LIVE TRAIN OPERATIONS
-- ============================================================================

CREATE TABLE live_train_runs (
    live_run_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    journey_date DATE NOT NULL,
    current_station_id INT,
    next_station_id INT,
    status ENUM('NOT_STARTED','RUNNING','DELAYED','HALTED','ARRIVED','CANCELLED','TERMINATED') DEFAULT 'NOT_STARTED',
    delay_minutes INT DEFAULT 0,
    last_updated DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(current_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(next_station_id) REFERENCES stations(station_id),
    UNIQUE(train_id,journey_date)
);

CREATE TABLE live_station_events (
    event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    live_run_id BIGINT NOT NULL,
    station_id INT NOT NULL,
    scheduled_arrival TIME,
    actual_arrival DATETIME,
    scheduled_departure TIME,
    actual_departure DATETIME,
    platform_number VARCHAR(10),
    delay_minutes INT DEFAULT 0,
    FOREIGN KEY(live_run_id) REFERENCES live_train_runs(live_run_id) ON DELETE CASCADE,
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE train_coach_composition_changes (
    composition_change_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    journey_date DATE NOT NULL,
    old_coach_number VARCHAR(10),
    new_coach_number VARCHAR(10),
    class_id INT,
    reason VARCHAR(500),
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(class_id) REFERENCES classes(class_id)
);

-- ============================================================================
-- 10. TDR / TRAIN DISRUPTION
-- ============================================================================

CREATE TABLE tdr_requests (
    tdr_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    reason ENUM('TRAIN_LATE','TRAIN_CANCELLED','AC_FAILURE','PARTY_NOT_TRAVELLED','TRAIN_DIVERTED','NO_ROOM','OTHER') NOT NULL,
    description VARCHAR(1000),
    filed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    status ENUM('PENDING','UNDER_REVIEW','APPROVED','REJECTED') DEFAULT 'PENDING',
    refund_amount DECIMAL(12,2),
    reviewed_by BIGINT,
    reviewed_at DATETIME,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(reviewed_by) REFERENCES staff_users(staff_id)
);

-- ============================================================================
-- 11. CATERING / FOOD
-- ============================================================================

CREATE TABLE catering_vendors (
    vendor_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    vendor_name VARCHAR(150) NOT NULL,
    station_id INT,
    phone VARCHAR(20),
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE catering_menu (
    menu_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    vendor_id BIGINT NOT NULL,
    item_name VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    food_type ENUM('VEG','NON_VEG','JAIN','BEVERAGE') NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    is_available BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(vendor_id) REFERENCES catering_vendors(vendor_id)
);

CREATE TABLE catering_orders (
    catering_order_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    vendor_id BIGINT,
    delivery_station_id INT,
    order_status ENUM('PLACED','CONFIRMED','PREPARING','OUT_FOR_DELIVERY','DELIVERED','CANCELLED') DEFAULT 'PLACED',
    total_amount DECIMAL(12,2) DEFAULT 0,
    ordered_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(vendor_id) REFERENCES catering_vendors(vendor_id),
    FOREIGN KEY(delivery_station_id) REFERENCES stations(station_id)
);

CREATE TABLE catering_order_items (
    catering_order_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    catering_order_id BIGINT NOT NULL,
    menu_item_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    FOREIGN KEY(catering_order_id) REFERENCES catering_orders(catering_order_id) ON DELETE CASCADE,
    FOREIGN KEY(menu_item_id) REFERENCES catering_menu(menu_item_id)
);

-- ============================================================================
-- 12. INSURANCE / ASSISTANCE / CAB
-- ============================================================================

CREATE TABLE insurance_plans (
    insurance_plan_id INT AUTO_INCREMENT PRIMARY KEY,
    plan_name VARCHAR(120) NOT NULL,
    premium DECIMAL(10,2) NOT NULL,
    coverage_amount DECIMAL(14,2) NOT NULL,
    terms VARCHAR(1000),
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE travel_insurance (
    insurance_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    insurance_plan_id INT NOT NULL,
    nominee_name VARCHAR(120),
    nominee_phone VARCHAR(20),
    premium_amount DECIMAL(10,2) NOT NULL,
    coverage_amount DECIMAL(14,2) NOT NULL,
    status ENUM('ACTIVE','CANCELLED','CLAIMED') DEFAULT 'ACTIVE',
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(insurance_plan_id) REFERENCES insurance_plans(insurance_plan_id)
);

CREATE TABLE insurance_claims (
    claim_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    insurance_id BIGINT NOT NULL,
    claim_reason VARCHAR(500) NOT NULL,
    claim_amount DECIMAL(14,2) NOT NULL,
    status ENUM('FILED','UNDER_REVIEW','APPROVED','REJECTED','PAID') DEFAULT 'FILED',
    filed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(insurance_id) REFERENCES travel_insurance(insurance_id)
);

CREATE TABLE assistance_requests (
    assistance_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    station_id INT NOT NULL,
    assistance_type ENUM('WHEELCHAIR','BATTERY_CAR','PORTER','MEDICAL','ELDERLY_ASSISTANCE','OTHER') NOT NULL,
    request_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    scheduled_time DATETIME,
    status ENUM('REQUESTED','ASSIGNED','IN_PROGRESS','COMPLETED','CANCELLED') DEFAULT 'REQUESTED',
    remarks VARCHAR(500),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr),
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE cab_providers (
    provider_id INT AUTO_INCREMENT PRIMARY KEY,
    provider_name VARCHAR(120) NOT NULL,
    phone VARCHAR(20),
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE cab_bookings (
    cab_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    pnr BIGINT,
    provider_id INT NOT NULL,
    pickup_station_id INT,
    drop_address VARCHAR(500),
    cab_type VARCHAR(60),
    fare DECIMAL(12,2) NOT NULL,
    booking_status ENUM('REQUESTED','CONFIRMED','DRIVER_ASSIGNED','COMPLETED','CANCELLED') DEFAULT 'REQUESTED',
    booking_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL,
    FOREIGN KEY(provider_id) REFERENCES cab_providers(provider_id),
    FOREIGN KEY(pickup_station_id) REFERENCES stations(station_id)
);

-- ============================================================================
-- 13. HOTEL / TOURISM
-- ============================================================================

CREATE TABLE hotels (
    hotel_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    hotel_name VARCHAR(180) NOT NULL,
    city VARCHAR(100) NOT NULL,
    station_id INT,
    address VARCHAR(500),
    star_rating DECIMAL(2,1),
    phone VARCHAR(20),
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE hotel_room_types (
    room_type_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    hotel_id BIGINT NOT NULL,
    room_type_name VARCHAR(100) NOT NULL,
    max_guests INT NOT NULL,
    price_per_night DECIMAL(12,2) NOT NULL,
    total_rooms INT NOT NULL,
    FOREIGN KEY(hotel_id) REFERENCES hotels(hotel_id) ON DELETE CASCADE
);

CREATE TABLE hotel_bookings (
    hotel_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    pnr BIGINT,
    room_type_id BIGINT NOT NULL,
    check_in DATE NOT NULL,
    check_out DATE NOT NULL,
    guests INT NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    status ENUM('BOOKED','CHECKED_IN','CHECKED_OUT','CANCELLED') DEFAULT 'BOOKED',
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL,
    FOREIGN KEY(room_type_id) REFERENCES hotel_room_types(room_type_id)
);

CREATE TABLE tourism_destinations (
    destination_id INT AUTO_INCREMENT PRIMARY KEY,
    destination_name VARCHAR(150) NOT NULL,
    city VARCHAR(100),
    state_id INT,
    description VARCHAR(1000),
    FOREIGN KEY(state_id) REFERENCES states(state_id)
);

CREATE TABLE tour_packages (
    package_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    package_name VARCHAR(180) NOT NULL,
    destination_id INT NOT NULL,
    duration_days INT NOT NULL,
    base_price DECIMAL(14,2) NOT NULL,
    description VARCHAR(1500),
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
    FOREIGN KEY(destination_id) REFERENCES tourism_destinations(destination_id)
);

CREATE TABLE tour_package_itinerary (
    itinerary_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    package_id BIGINT NOT NULL,
    day_number INT NOT NULL,
    title VARCHAR(180) NOT NULL,
    details VARCHAR(1500),
    FOREIGN KEY(package_id) REFERENCES tour_packages(package_id) ON DELETE CASCADE
);

CREATE TABLE tour_bookings (
    tour_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    package_id BIGINT NOT NULL,
    booking_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    travel_date DATE NOT NULL,
    travellers INT NOT NULL,
    total_amount DECIMAL(14,2) NOT NULL,
    status ENUM('BOOKED','IN_PROGRESS','COMPLETED','CANCELLED') DEFAULT 'BOOKED',
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(package_id) REFERENCES tour_packages(package_id)
);

-- ============================================================================
-- 14. PARCEL
-- ============================================================================

CREATE TABLE parcel_types (
    parcel_type_id INT AUTO_INCREMENT PRIMARY KEY,
    type_name VARCHAR(100) NOT NULL,
    base_rate_per_kg DECIMAL(10,2) NOT NULL
);

CREATE TABLE parcel_bookings (
    parcel_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    parcel_number VARCHAR(50) UNIQUE NOT NULL,
    sender_name VARCHAR(120) NOT NULL,
    sender_phone VARCHAR(20),
    receiver_name VARCHAR(120) NOT NULL,
    receiver_phone VARCHAR(20),
    source_station_id INT NOT NULL,
    destination_station_id INT NOT NULL,
    parcel_type_id INT NOT NULL,
    weight_kg DECIMAL(10,2) NOT NULL,
    declared_value DECIMAL(14,2),
    freight_amount DECIMAL(12,2) NOT NULL,
    insurance_amount DECIMAL(12,2) DEFAULT 0,
    status ENUM('BOOKED','RECEIVED','LOADED','IN_TRANSIT','UNLOADED','DELIVERED','CANCELLED') DEFAULT 'BOOKED',
    booked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(source_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(destination_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(parcel_type_id) REFERENCES parcel_types(parcel_type_id)
);

CREATE TABLE parcel_tracking (
    tracking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    parcel_booking_id BIGINT NOT NULL,
    station_id INT,
    status VARCHAR(100) NOT NULL,
    remarks VARCHAR(500),
    event_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(parcel_booking_id) REFERENCES parcel_bookings(parcel_booking_id) ON DELETE CASCADE,
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

-- ============================================================================
-- 15. SUPPORT / NOTIFICATIONS / REVIEWS
-- ============================================================================

CREATE TABLE support_categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE support_tickets (
    ticket_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ticket_number VARCHAR(40) UNIQUE NOT NULL,
    user_id BIGINT NOT NULL,
    pnr BIGINT,
    category_id INT NOT NULL,
    subject VARCHAR(200) NOT NULL,
    description VARCHAR(2000) NOT NULL,
    priority ENUM('LOW','MEDIUM','HIGH','URGENT') DEFAULT 'MEDIUM',
    status ENUM('OPEN','ASSIGNED','IN_PROGRESS','WAITING_USER','RESOLVED','CLOSED') DEFAULT 'OPEN',
    assigned_staff_id BIGINT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL,
    FOREIGN KEY(category_id) REFERENCES support_categories(category_id),
    FOREIGN KEY(assigned_staff_id) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

CREATE TABLE support_messages (
    message_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ticket_id BIGINT NOT NULL,
    sender_user_id BIGINT,
    sender_staff_id BIGINT,
    message_text VARCHAR(3000) NOT NULL,
    sent_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(ticket_id) REFERENCES support_tickets(ticket_id) ON DELETE CASCADE,
    FOREIGN KEY(sender_user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    FOREIGN KEY(sender_staff_id) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

CREATE TABLE notifications (
    notification_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT,
    notification_type ENUM('BOOKING','PAYMENT','REFUND','TRAIN_DELAY','PLATFORM','COACH','CANCELLATION','TDR','PROMOTION','SUPPORT','SYSTEM') NOT NULL,
    channel ENUM('IN_APP','SMS','EMAIL','PUSH') NOT NULL,
    title VARCHAR(200) NOT NULL,
    message VARCHAR(2000) NOT NULL,
    reference_type VARCHAR(60),
    reference_id VARCHAR(100),
    status ENUM('QUEUED','SENT','FAILED','READ') DEFAULT 'QUEUED',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    sent_at DATETIME,
    read_at DATETIME,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE notification_preferences (
    preference_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    sms_enabled BOOLEAN DEFAULT TRUE,
    email_enabled BOOLEAN DEFAULT TRUE,
    push_enabled BOOLEAN DEFAULT TRUE,
    marketing_enabled BOOLEAN DEFAULT FALSE,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE train_reviews (
    review_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    train_id INT NOT NULL,
    pnr BIGINT,
    rating INT NOT NULL CHECK(rating BETWEEN 1 AND 5),
    cleanliness_rating INT CHECK(cleanliness_rating BETWEEN 1 AND 5),
    punctuality_rating INT CHECK(punctuality_rating BETWEEN 1 AND 5),
    staff_rating INT CHECK(staff_rating BETWEEN 1 AND 5),
    comment VARCHAR(1000),
    review_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL
);

CREATE TABLE review_replies (
    reply_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    review_id BIGINT NOT NULL,
    staff_id BIGINT,
    reply_text VARCHAR(1500) NOT NULL,
    replied_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(review_id) REFERENCES train_reviews(review_id) ON DELETE CASCADE,
    FOREIGN KEY(staff_id) REFERENCES staff_users(staff_id)
);

-- ============================================================================
-- 16. COUPONS / OFFERS / CMS / CONFIG
-- ============================================================================

CREATE TABLE coupons (
    coupon_id INT AUTO_INCREMENT PRIMARY KEY,
    coupon_code VARCHAR(40) UNIQUE NOT NULL,
    description VARCHAR(500),
    discount_type ENUM('PERCENT','FIXED') NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    max_discount DECIMAL(10,2),
    min_booking_amount DECIMAL(10,2) DEFAULT 0,
    valid_from DATETIME NOT NULL,
    valid_until DATETIME NOT NULL,
    usage_limit INT,
    per_user_limit INT DEFAULT 1,
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE coupon_usages (
    coupon_usage_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    coupon_id INT NOT NULL,
    user_id BIGINT NOT NULL,
    pnr BIGINT,
    discount_amount DECIMAL(10,2) NOT NULL,
    used_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(coupon_id) REFERENCES coupons(coupon_id),
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL
);

CREATE TABLE system_settings (
    setting_id INT AUTO_INCREMENT PRIMARY KEY,
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value VARCHAR(1000) NOT NULL,
    value_type ENUM('STRING','INT','DECIMAL','BOOLEAN','JSON') DEFAULT 'STRING',
    description VARCHAR(500),
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

CREATE TABLE cms_pages (
    page_id INT AUTO_INCREMENT PRIMARY KEY,
    page_slug VARCHAR(120) UNIQUE NOT NULL,
    title VARCHAR(200) NOT NULL,
    content LONGTEXT,
    status ENUM('DRAFT','PUBLISHED','ARCHIVED') DEFAULT 'DRAFT',
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- ============================================================================
-- 17. AUDIT / API / FINANCE RECONCILIATION
-- ============================================================================

CREATE TABLE audit_logs (
    audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    actor_type ENUM('USER','STAFF','SYSTEM','API') NOT NULL,
    actor_id BIGINT,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100),
    entity_id VARCHAR(100),
    old_data JSON,
    new_data JSON,
    ip_address VARCHAR(45),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE api_clients (
    api_client_id INT AUTO_INCREMENT PRIMARY KEY,
    client_name VARCHAR(150) NOT NULL,
    client_key VARCHAR(120) UNIQUE NOT NULL,
    status ENUM('ACTIVE','REVOKED') DEFAULT 'ACTIVE',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE api_request_logs (
    api_log_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    api_client_id INT,
    endpoint VARCHAR(300) NOT NULL,
    http_method VARCHAR(10) NOT NULL,
    request_id VARCHAR(100),
    response_code INT,
    response_time_ms INT,
    requested_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(api_client_id) REFERENCES api_clients(api_client_id)
);

CREATE TABLE finance_reconciliation (
    reconciliation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    payment_id BIGINT,
    gateway_reference VARCHAR(150),
    gateway_amount DECIMAL(12,2),
    system_amount DECIMAL(12,2),
    difference_amount DECIMAL(12,2),
    reconciliation_status ENUM('MATCHED','MISMATCH','PENDING') DEFAULT 'PENDING',
    reconciled_at DATETIME,
    FOREIGN KEY(payment_id) REFERENCES payments(payment_id)
);

-- ============================================================================
-- 18. INDEXES
-- ============================================================================

CREATE INDEX idx_station_code ON stations(station_code);
CREATE INDEX idx_train_number ON trains(train_number);
CREATE INDEX idx_route_train_stop ON train_routes(train_id,stop_number);
CREATE INDEX idx_route_station ON train_routes(station_id);
CREATE INDEX idx_booking_user_date ON bookings(user_id,journey_date);
CREATE INDEX idx_booking_train_date ON bookings(train_id,journey_date);
CREATE INDEX idx_booking_status ON bookings(booking_status);
CREATE INDEX idx_booking_passenger_pnr ON booking_passengers(pnr);
CREATE INDEX idx_allocation_date ON seat_allocations(journey_date,allocation_status);
CREATE INDEX idx_rac_date ON rac_allocations(journey_date,status);
CREATE INDEX idx_waitlist_lookup ON waitlists(train_id,class_id,journey_date,current_status,waitlist_number);
CREATE INDEX idx_payment_pnr ON payments(pnr,payment_status);
CREATE INDEX idx_notification_user ON notifications(user_id,status);
CREATE INDEX idx_live_train_date ON live_train_runs(train_id,journey_date);
CREATE INDEX idx_parcel_number ON parcel_bookings(parcel_number);
CREATE INDEX idx_support_user ON support_tickets(user_id,status);

-- ============================================================================
-- 19. FUNCTIONS
-- ============================================================================

DELIMITER $$

CREATE FUNCTION fn_age_on_date(p_dob DATE,p_on_date DATE)
RETURNS INT DETERMINISTIC
BEGIN
    RETURN TIMESTAMPDIFF(YEAR,p_dob,p_on_date)
           - (DATE_FORMAT(p_on_date,'%m%d') < DATE_FORMAT(p_dob,'%m%d'));
END$$

CREATE FUNCTION fn_basic_fare(p_distance INT,p_class_id INT)
RETURNS DECIMAL(12,2) DETERMINISTIC
BEGIN
    DECLARE v_rate DECIMAL(8,2);
    SELECT fare_per_km INTO v_rate FROM classes WHERE class_id=p_class_id;
    RETURN ROUND(p_distance*v_rate,2);
END$$

CREATE FUNCTION fn_tatkal_fare(p_base DECIMAL(12,2),p_class_id INT)
RETURNS DECIMAL(12,2) DETERMINISTIC
BEGIN
    DECLARE v_markup DECIMAL(6,2) DEFAULT 0;
    SELECT markup_percent INTO v_markup
    FROM tatkal_rules WHERE class_id=p_class_id LIMIT 1;
    RETURN ROUND(p_base+(p_base*v_markup/100),2);
END$$

CREATE FUNCTION fn_refund_percent(p_journey_date DATE,p_departure_time TIME,p_cancel_time DATETIME,p_status VARCHAR(30))
RETURNS DECIMAL(6,2) DETERMINISTIC
BEGIN
    DECLARE v_departure DATETIME;
    DECLARE v_hours INT;
    DECLARE v_pct DECIMAL(6,2) DEFAULT 0;
    SET v_departure=TIMESTAMP(p_journey_date,p_departure_time);
    SET v_hours=TIMESTAMPDIFF(HOUR,p_cancel_time,v_departure);

    SELECT refund_percent INTO v_pct
    FROM refund_policies
    WHERE v_hours>=min_hours_before_departure
      AND (max_hours_before_departure IS NULL OR v_hours<max_hours_before_departure)
      AND (applicable_status='ALL' OR applicable_status=p_status)
    ORDER BY min_hours_before_departure DESC
    LIMIT 1;
    RETURN COALESCE(v_pct,0);
END$$

DELIMITER ;

-- ============================================================================
-- 20. PROCEDURES: SEAT GENERATION / SEARCH / BOOKING
-- ============================================================================

DELIMITER $$

CREATE PROCEDURE sp_generate_seats(IN p_coach_id INT,IN p_total_berths INT)
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE pos INT;
    DECLARE btype VARCHAR(20);

    WHILE i<=p_total_berths DO
        SET pos=((i-1)%8)+1;
        SET btype=CASE
            WHEN pos IN(1,4) THEN 'LOWER'
            WHEN pos IN(2,5) THEN 'MIDDLE'
            WHEN pos IN(3,6) THEN 'UPPER'
            WHEN pos=7 THEN 'SIDE_LOWER'
            ELSE 'SIDE_UPPER'
        END;

        INSERT INTO seats(coach_id,seat_number,berth_type,is_rac_seat)
        VALUES(p_coach_id,i,btype,FALSE);
        SET i=i+1;
    END WHILE;
END$$

CREATE PROCEDURE sp_search_trains(
    IN p_source_code VARCHAR(10),
    IN p_destination_code VARCHAR(10),
    IN p_journey_date DATE
)
BEGIN
    SELECT t.train_number,t.train_name,
           src.station_code source_code,dst.station_code destination_code,
           r1.departure_time,r2.arrival_time,
           (r2.distance_from_source_km-r1.distance_from_source_km) distance_km
    FROM trains t
    JOIN stations src ON src.station_id=t.source_station_id
    JOIN stations dst ON dst.station_id=t.destination_station_id
    JOIN train_routes r1 ON r1.train_id=t.train_id AND r1.station_id=src.station_id
    JOIN train_routes r2 ON r2.train_id=t.train_id AND r2.station_id=dst.station_id
    WHERE src.station_code=p_source_code
      AND dst.station_code=p_destination_code
      AND t.service_status='ACTIVE'
      AND EXISTS(
          SELECT 1 FROM train_running_days d
          WHERE d.train_id=t.train_id
          AND d.day_of_week=ELT(WEEKDAY(p_journey_date)+1,'MON','TUE','WED','THU','FRI','SAT','SUN')
      )
      AND NOT EXISTS(
          SELECT 1 FROM train_service_exceptions e
          WHERE e.train_id=t.train_id
            AND e.journey_date=p_journey_date
            AND e.exception_type='CANCELLED'
      )
    ORDER BY r1.departure_time;
END$$

CREATE PROCEDURE sp_availability(
    IN p_train_id INT,
    IN p_class_id INT,
    IN p_quota_id INT,
    IN p_journey_date DATE
)
BEGIN
    SELECT
        t.train_number,t.train_name,c.class_code,c.class_name,
        q.quota_code,q.quota_name,
        tcq.quota_seats,
        (
            tcq.quota_seats-
            COALESCE((
                SELECT COUNT(*)
                FROM booking_passengers bp
                JOIN bookings b ON b.pnr=bp.pnr
                WHERE b.train_id=p_train_id
                  AND b.class_id=p_class_id
                  AND b.quota_id=p_quota_id
                  AND b.journey_date=p_journey_date
                  AND bp.status='CONFIRMED'
            ),0)
        ) AS estimated_confirmed_available,
        COALESCE((
            SELECT rp.rac_capacity*2-rp.slots_used
            FROM rac_pools rp
            WHERE rp.train_id=p_train_id AND rp.class_id=p_class_id
              AND rp.journey_date=p_journey_date
        ),0) AS rac_slots_available,
        COALESCE((
            SELECT COUNT(*) FROM waitlists w
            WHERE w.train_id=p_train_id AND w.class_id=p_class_id
              AND w.journey_date=p_journey_date AND w.current_status='ACTIVE'
        ),0) AS active_waitlist
    FROM train_class_quotas tcq
    JOIN train_classes tc ON tc.train_class_id=tcq.train_class_id
    JOIN trains t ON t.train_id=tc.train_id
    JOIN classes c ON c.class_id=tc.class_id
    JOIN quota_types q ON q.quota_id=tcq.quota_id
    WHERE tc.train_id=p_train_id AND tc.class_id=p_class_id AND tcq.quota_id=p_quota_id;
END$$

CREATE PROCEDURE sp_create_booking(
    IN p_user_id BIGINT,
    IN p_train_id INT,
    IN p_class_id INT,
    IN p_quota_id INT,
    IN p_source_id INT,
    IN p_destination_id INT,
    IN p_boarding_id INT,
    IN p_journey_date DATE,
    IN p_total_passengers INT,
    IN p_is_tatkal BOOLEAN,
    IN p_is_premium_tatkal BOOLEAN,
    IN p_auto_upgrade BOOLEAN,
    IN p_contact_email VARCHAR(150),
    IN p_contact_phone VARCHAR(20),
    IN p_total_fare DECIMAL(12,2)
)
BEGIN
    DECLARE v_pnr BIGINT;

    IF p_journey_date<CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Journey date cannot be in the past';
    END IF;

    INSERT INTO bookings(
        user_id,train_id,class_id,quota_id,source_station_id,destination_station_id,
        boarding_station_id,journey_date,total_passengers,total_fare,base_fare,
        is_tatkal,is_premium_tatkal,auto_upgrade_requested,contact_email,contact_phone
    )
    VALUES(
        p_user_id,p_train_id,p_class_id,p_quota_id,p_source_id,p_destination_id,
        p_boarding_id,p_journey_date,p_total_passengers,p_total_fare,p_total_fare,
        p_is_tatkal,p_is_premium_tatkal,p_auto_upgrade,p_contact_email,p_contact_phone
    );

    SET v_pnr=LAST_INSERT_ID();

    INSERT INTO booking_status_history(pnr,new_status,reason)
    VALUES(v_pnr,'PAYMENT_PENDING','Booking created');

    SELECT v_pnr AS pnr,'PAYMENT_PENDING' AS booking_status;
END$$

-- Add a passenger to an existing booking.
CREATE PROCEDURE sp_add_booking_passenger(
    IN p_pnr BIGINT,
    IN p_passenger_master_id BIGINT,
    IN p_name VARCHAR(120),
    IN p_dob DATE,
    IN p_age INT,
    IN p_gender ENUM('M','F','O'),
    IN p_berth_pref ENUM('LOWER','MIDDLE','UPPER','SIDE_LOWER','SIDE_UPPER','NO_PREFERENCE'),
    IN p_concession_id INT
)
BEGIN
    INSERT INTO booking_passengers(
        pnr,passenger_master_id,passenger_name,date_of_birth,age,gender,
        berth_preference,concession_id
    )
    VALUES(
        p_pnr,p_passenger_master_id,p_name,p_dob,p_age,p_gender,
        p_berth_pref,p_concession_id
    );

    UPDATE bookings
    SET total_passengers=(
        SELECT COUNT(*) FROM booking_passengers WHERE pnr=p_pnr
    )
    WHERE pnr=p_pnr;

    SELECT * FROM booking_passengers WHERE pnr=p_pnr ORDER BY booking_passenger_id;
END$$

-- Payment success starts reservation allocation.
CREATE PROCEDURE sp_confirm_payment(IN p_payment_id BIGINT)
BEGIN
    DECLARE v_pnr BIGINT;
    SELECT pnr INTO v_pnr FROM payments WHERE payment_id=p_payment_id;

    UPDATE payments
    SET payment_status='SUCCESS',completed_at=NOW()
    WHERE payment_id=p_payment_id;

    UPDATE bookings
    SET booking_status='CONFIRMED'
    WHERE pnr=v_pnr AND booking_status='PAYMENT_PENDING';

    INSERT INTO booking_status_history(pnr,new_status,reason)
    VALUES(v_pnr,'CONFIRMED','Payment successful');

    SELECT v_pnr AS pnr,'Payment successful; booking marked CONFIRMED.' AS message;
END$$

-- Allocate one passenger to the first free physical seat.
CREATE PROCEDURE sp_allocate_confirmed_seat(
    IN p_booking_passenger_id BIGINT,
    IN p_journey_date DATE,
    IN p_train_id INT,
    IN p_class_id INT
)
BEGIN
    DECLARE v_seat BIGINT DEFAULT NULL;

    SELECT s.seat_id INTO v_seat
    FROM seats s
    JOIN train_coaches tc ON tc.coach_id=s.coach_id
    WHERE tc.train_id=p_train_id
      AND tc.class_id=p_class_id
      AND s.is_active=TRUE
      AND s.is_rac_seat=FALSE
      AND NOT EXISTS(
          SELECT 1 FROM seat_allocations a
          WHERE a.seat_id=s.seat_id
            AND a.journey_date=p_journey_date
            AND a.allocation_status='CONFIRMED'
      )
      AND NOT EXISTS(
          SELECT 1 FROM seat_blocks sb
          WHERE sb.seat_id=s.seat_id AND sb.journey_date=p_journey_date
      )
    ORDER BY tc.position_order,s.seat_number
    LIMIT 1;

    IF v_seat IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No confirmed seat available';
    END IF;

    INSERT INTO seat_allocations(
        booking_passenger_id,seat_id,journey_date,allocation_status
    )
    VALUES(p_booking_passenger_id,v_seat,p_journey_date,'CONFIRMED');

    UPDATE booking_passengers
    SET status='CONFIRMED'
    WHERE booking_passenger_id=p_booking_passenger_id;

    SELECT v_seat AS seat_id,'CONFIRMED' AS status;
END$$

CREATE PROCEDURE sp_cancel_booking(IN p_pnr BIGINT,IN p_user_id BIGINT,IN p_reason VARCHAR(500))
BEGIN
    DECLARE v_status VARCHAR(40);
    DECLARE v_fare DECIMAL(12,2);
    DECLARE v_pct DECIMAL(6,2) DEFAULT 0;
    DECLARE v_departure_time TIME;
    DECLARE v_train_id INT;
    DECLARE v_class_id INT;
    DECLARE v_train_source INT;

    SELECT booking_status,total_fare,train_id,class_id
    INTO v_status,v_fare,v_train_id,v_class_id
    FROM bookings WHERE pnr=p_pnr AND user_id=p_user_id;

    SELECT departure_time INTO v_departure_time
    FROM train_routes
    WHERE train_id=v_train_id
    ORDER BY stop_number LIMIT 1;

    SET v_pct=fn_refund_percent(
        (SELECT journey_date FROM bookings WHERE pnr=p_pnr),
        v_departure_time,NOW(),v_status
    );

    UPDATE bookings SET booking_status='CANCELLED' WHERE pnr=p_pnr;

    UPDATE booking_passengers
    SET status='CANCELLED'
    WHERE pnr=p_pnr AND status<>'CANCELLED';

    UPDATE seat_allocations
    SET allocation_status='RELEASED',released_at=NOW()
    WHERE booking_passenger_id IN(
        SELECT booking_passenger_id FROM booking_passengers WHERE pnr=p_pnr
    ) AND allocation_status IN('CONFIRMED','RAC');

    INSERT INTO cancellations(
        pnr,cancelled_by_user_id,refund_percent,refund_amount,
        cancellation_charge,reason
    )
    VALUES(
        p_pnr,p_user_id,v_pct,
        ROUND(v_fare*v_pct/100,2),
        ROUND(v_fare-(v_fare*v_pct/100),2),
        p_reason
    );

    INSERT INTO refunds(
        pnr,refund_amount,refund_reference,refund_status,reason
    )
    VALUES(
        p_pnr,ROUND(v_fare*v_pct/100,2),
        CONCAT('RF-',p_pnr,'-',UNIX_TIMESTAMP()),
        'INITIATED',p_reason
    );

    INSERT INTO booking_status_history(pnr,old_status,new_status,reason)
    VALUES(p_pnr,v_status,'CANCELLED',p_reason);

    SELECT p_pnr AS pnr,v_pct AS refund_percent,
           ROUND(v_fare*v_pct/100,2) AS refund_amount;
END$$

CREATE PROCEDURE sp_change_boarding_point(
    IN p_pnr BIGINT,
    IN p_new_station_id INT,
    IN p_user_id BIGINT
)
BEGIN
    DECLARE v_old INT;
    DECLARE v_chart BOOLEAN;
    DECLARE v_train INT;

    SELECT boarding_station_id,chart_prepared,train_id
    INTO v_old,v_chart,v_train
    FROM bookings WHERE pnr=p_pnr AND user_id=p_user_id;

    IF v_chart THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Boarding point cannot be changed after chart preparation';
    END IF;

    IF NOT EXISTS(
        SELECT 1 FROM train_routes
        WHERE train_id=v_train AND station_id=p_new_station_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='New boarding station is not on this train route';
    END IF;

    UPDATE bookings
    SET boarding_station_id=p_new_station_id
    WHERE pnr=p_pnr;

    INSERT INTO boarding_point_changes(
        pnr,old_station_id,new_station_id,changed_by_user_id
    )
    VALUES(p_pnr,v_old,p_new_station_id,p_user_id);

    SELECT 'Boarding point updated successfully' AS message;
END$$

CREATE PROCEDURE sp_file_tdr(
    IN p_pnr BIGINT,
    IN p_reason ENUM('TRAIN_LATE','TRAIN_CANCELLED','AC_FAILURE','PARTY_NOT_TRAVELLED','TRAIN_DIVERTED','NO_ROOM','OTHER'),
    IN p_description VARCHAR(1000)
)
BEGIN
    INSERT INTO tdr_requests(pnr,reason,description)
    VALUES(p_pnr,p_reason,p_description);

    SELECT LAST_INSERT_ID() AS tdr_id,'TDR filed successfully' AS message;
END$$

CREATE PROCEDURE sp_pnr_enquiry(IN p_pnr BIGINT)
BEGIN
    SELECT
        b.pnr,t.train_number,t.train_name,
        c.class_code,c.class_name,
        q.quota_code,q.quota_name,
        src.station_code AS source_code,src.station_name AS source_station,
        dst.station_code AS destination_code,dst.station_name AS destination_station,
        bp.station_code AS boarding_code,bp.station_name AS boarding_station,
        b.journey_date,b.booking_status,b.chart_prepared,
        p.booking_passenger_id,p.passenger_name,p.age,p.gender,
        p.status AS passenger_status,p.berth_preference,
        s.seat_number,s.berth_type,
        tc.coach_number,
        w.waitlist_type,w.waitlist_number
    FROM bookings b
    JOIN trains t ON t.train_id=b.train_id
    JOIN classes c ON c.class_id=b.class_id
    JOIN quota_types q ON q.quota_id=b.quota_id
    JOIN stations src ON src.station_id=b.source_station_id
    JOIN stations dst ON dst.station_id=b.destination_station_id
    JOIN stations bp ON bp.station_id=b.boarding_station_id
    LEFT JOIN booking_passengers p ON p.pnr=b.pnr
    LEFT JOIN seat_allocations sa
      ON sa.booking_passenger_id=p.booking_passenger_id
     AND sa.journey_date=b.journey_date
     AND sa.allocation_status='CONFIRMED'
    LEFT JOIN seats s ON s.seat_id=sa.seat_id
    LEFT JOIN train_coaches tc ON tc.coach_id=s.coach_id
    LEFT JOIN waitlists w ON w.booking_passenger_id=p.booking_passenger_id
     AND w.current_status='ACTIVE'
    WHERE b.pnr=p_pnr
    ORDER BY p.booking_passenger_id;
END$$

-- ============================================================================
-- 21. TRIGGERS
-- ============================================================================

CREATE TRIGGER trg_booking_status_audit
AFTER UPDATE ON bookings
FOR EACH ROW
BEGIN
    IF OLD.booking_status<>NEW.booking_status THEN
        INSERT INTO booking_status_history(pnr,old_status,new_status,reason)
        VALUES(NEW.pnr,OLD.booking_status,NEW.booking_status,'Automatic status history');
    END IF;
END$$

CREATE TRIGGER trg_payment_success_booking
AFTER UPDATE ON payments
FOR EACH ROW
BEGIN
    IF NEW.payment_status='SUCCESS' AND OLD.payment_status<>'SUCCESS' THEN
        UPDATE bookings
        SET booking_status='CONFIRMED'
        WHERE pnr=NEW.pnr AND booking_status='PAYMENT_PENDING';
    END IF;
END$$

CREATE TRIGGER trg_validate_passenger_age
BEFORE INSERT ON booking_passengers
FOR EACH ROW
BEGIN
    IF NEW.age<0 OR NEW.age>120 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid passenger age';
    END IF;
END$$

CREATE TRIGGER trg_validate_boarding_point
BEFORE INSERT ON bookings
FOR EACH ROW
BEGIN
    IF NOT EXISTS(
        SELECT 1 FROM train_routes
        WHERE train_id=NEW.train_id AND station_id=NEW.boarding_station_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Boarding station must belong to train route';
    END IF;
END$$

DELIMITER ;

-- ============================================================================
-- 22. VIEWS
-- ============================================================================

CREATE VIEW vw_pnr_status AS
SELECT
    b.pnr,u.full_name AS booked_by,
    t.train_number,t.train_name,
    b.journey_date,b.booking_status,
    c.class_code,c.class_name,
    q.quota_code,q.quota_name,
    src.station_name AS source_station,
    dst.station_name AS destination_station,
    bp.station_name AS boarding_station,
    b.total_passengers,b.total_fare
FROM bookings b
JOIN users u ON u.user_id=b.user_id
JOIN trains t ON t.train_id=b.train_id
JOIN classes c ON c.class_id=b.class_id
JOIN quota_types q ON q.quota_id=b.quota_id
JOIN stations src ON src.station_id=b.source_station_id
JOIN stations dst ON dst.station_id=b.destination_station_id
JOIN stations bp ON bp.station_id=b.boarding_station_id;

CREATE VIEW vw_passenger_seat_status AS
SELECT
    b.pnr,b.journey_date,b.train_id,b.class_id,
    bp.booking_passenger_id,bp.passenger_name,bp.status,
    tc.coach_number,s.seat_number,s.berth_type,
    sa.allocation_status
FROM bookings b
JOIN booking_passengers bp ON bp.pnr=b.pnr
LEFT JOIN seat_allocations sa
  ON sa.booking_passenger_id=bp.booking_passenger_id
 AND sa.journey_date=b.journey_date
LEFT JOIN seats s ON s.seat_id=sa.seat_id
LEFT JOIN train_coaches tc ON tc.coach_id=s.coach_id;

CREATE VIEW vw_train_live_status AS
SELECT
    t.train_number,t.train_name,l.journey_date,
    cs.station_name AS current_station,
    ns.station_name AS next_station,
    l.status,l.delay_minutes,l.last_updated
FROM live_train_runs l
JOIN trains t ON t.train_id=l.train_id
LEFT JOIN stations cs ON cs.station_id=l.current_station_id
LEFT JOIN stations ns ON ns.station_id=l.next_station_id;

CREATE VIEW vw_revenue_daily AS
SELECT DATE(completed_at) revenue_date,
       SUM(amount) total_payment,
       COUNT(*) successful_transactions
FROM payments
WHERE payment_status='SUCCESS'
GROUP BY DATE(completed_at);

CREATE VIEW vw_refund_summary AS
SELECT
    DATE(initiated_at) refund_date,
    COUNT(*) refund_count,
    SUM(refund_amount) total_refund
FROM refunds
WHERE refund_status IN('SUCCESS','PROCESSING','INITIATED')
GROUP BY DATE(initiated_at);

CREATE VIEW vw_support_dashboard AS
SELECT
    sc.category_name,
    COUNT(*) total_tickets,
    SUM(st.status IN('OPEN','ASSIGNED','IN_PROGRESS','WAITING_USER')) open_tickets,
    SUM(st.status IN('RESOLVED','CLOSED')) resolved_tickets
FROM support_tickets st
JOIN support_categories sc ON sc.category_id=st.category_id
GROUP BY sc.category_id,sc.category_name;

CREATE VIEW vw_parcel_tracking AS
SELECT
    p.parcel_number,p.sender_name,p.receiver_name,
    src.station_name source_station,dst.station_name destination_station,
    p.status,pt.status AS latest_event,pt.event_time
FROM parcel_bookings p
JOIN stations src ON src.station_id=p.source_station_id
JOIN stations dst ON dst.station_id=p.destination_station_id
LEFT JOIN parcel_tracking pt
  ON pt.tracking_id=(
      SELECT MAX(pt2.tracking_id)
      FROM parcel_tracking pt2
      WHERE pt2.parcel_booking_id=p.parcel_booking_id
  );

-- ============================================================================
-- 23. SAMPLE MASTER DATA
-- ============================================================================

INSERT INTO states(state_name) VALUES
('Delhi'),('Maharashtra'),('West Bengal'),('Tamil Nadu'),('Karnataka'),
('Madhya Pradesh'),('Rajasthan'),('Uttar Pradesh'),('Gujarat');

INSERT INTO railway_zones(zone_code,zone_name) VALUES
('NR','Northern Railway'),('WR','Western Railway'),('ER','Eastern Railway'),
('SR','Southern Railway'),('SWR','South Western Railway'),
('WCR','West Central Railway'),('CR','Central Railway');

INSERT INTO stations(station_code,station_name,city,state_id,zone_id,is_junction) VALUES
('NDLS','New Delhi','Delhi',1,1,TRUE),
('BCT','Mumbai Central','Mumbai',2,2,FALSE),
('HWH','Howrah Junction','Kolkata',3,3,TRUE),
('MAS','MGR Chennai Central','Chennai',4,4,TRUE),
('SBC','KSR Bengaluru City','Bengaluru',5,5,TRUE),
('BPL','Bhopal Junction','Bhopal',6,6,TRUE),
('NGP','Nagpur Junction','Nagpur',2,7,TRUE),
('JP','Jaipur Junction','Jaipur',7,1,TRUE),
('LKO','Lucknow NR','Lucknow',8,1,TRUE),
('ADI','Ahmedabad Junction','Ahmedabad',9,2,TRUE);

INSERT INTO station_platforms(station_id,platform_number) VALUES
(1,'1'),(1,'2'),(1,'3'),(1,'4'),(2,'1'),(2,'2'),(2,'3'),
(3,'1'),(3,'2'),(4,'1'),(4,'2'),(5,'1'),(6,'1'),(7,'1'),(8,'1'),(9,'1'),(10,'1');

INSERT INTO train_types(type_code,type_name,priority_level) VALUES
('RAJ','Rajdhani',1),('SHT','Shatabdi',1),('DUR','Duronto',2),
('SF','Superfast',3),('EXP','Express',4),('PAS','Passenger',5);

INSERT INTO trains(
    train_number,train_name,train_type_id,source_station_id,destination_station_id,
    total_distance_km,average_speed_kmph,pantry_available,onboard_wifi
) VALUES
('12951','Mumbai Rajdhani',1,2,1,1384,90,TRUE,TRUE),
('12302','Howrah Rajdhani',1,3,1,1447,85,TRUE,TRUE),
('12621','Tamil Nadu Express',5,1,4,2194,65,TRUE,FALSE),
('12002','Bhopal Shatabdi',2,1,6,708,75,TRUE,TRUE),
('16022','Kaveri Express',5,4,5,362,55,FALSE,FALSE),
('12956','Jaipur Mumbai Superfast',4,8,2,1150,68,FALSE,FALSE);

INSERT INTO train_running_days(train_id,day_of_week) VALUES
(1,'MON'),(1,'WED'),(1,'FRI'),(1,'SUN'),
(2,'TUE'),(2,'THU'),(2,'SAT'),
(3,'MON'),(3,'TUE'),(3,'WED'),(3,'THU'),(3,'FRI'),(3,'SAT'),(3,'SUN'),
(4,'MON'),(4,'TUE'),(4,'WED'),(4,'THU'),(4,'FRI'),(4,'SAT'),(4,'SUN'),
(5,'MON'),(5,'THU'),(6,'MON'),(6,'WED'),(6,'SAT');

INSERT INTO classes(class_code,class_name,fare_per_km,has_ac,berths_per_coach,max_passengers_per_booking) VALUES
('1A','AC First Class',3.00,TRUE,24,4),
('2A','AC 2 Tier',1.80,TRUE,48,6),
('3A','AC 3 Tier',1.20,TRUE,64,6),
('SL','Sleeper',0.50,FALSE,72,6),
('CC','AC Chair Car',1.30,TRUE,78,6),
('2S','Second Sitting',0.35,FALSE,108,6);

INSERT INTO coach_types(coach_code,coach_name,description) VALUES
('SLP','Sleeper Coach','Sleeper accommodation'),
('AC3','AC 3 Tier Coach','Three-tier AC'),
('AC2','AC 2 Tier Coach','Two-tier AC'),
('AC1','AC First Coach','First class AC'),
('CC','Chair Car','AC chair car'),
('2S','Second Sitting','Non-AC sitting');

INSERT INTO quota_types(quota_code,quota_name,priority_order,requires_document) VALUES
('GN','General',1,FALSE),('LD','Ladies',2,FALSE),('TQ','Tatkal',3,FALSE),
('PT','Premium Tatkal',4,FALSE),('SS','Senior Citizen',5,TRUE),
('PH','Divyangjan',6,TRUE),('FT','Foreign Tourist',7,TRUE),
('DF','Defence',8,TRUE),('HO','Headquarters',9,TRUE),
('RLWL','Remote Location WL',10,FALSE),('PQWL','Pooled Quota WL',11,FALSE);

INSERT INTO concession_types(concession_code,concession_name,discount_percent,min_age,max_age,gender_restriction,requires_document) VALUES
('SCM','Senior Citizen Male',40,60,120,'M',TRUE),
('SCF','Senior Citizen Female',50,58,120,'F',TRUE),
('CHILD','Child Concession',50,5,11,'ANY',FALSE),
('DIVYANG','Divyangjan Concession',50,1,120,'ANY',TRUE);

INSERT INTO tatkal_rules(class_id,booking_open_hour,booking_open_minute,markup_percent) VALUES
(2,10,0,30),(3,10,0,30),(4,11,0,30),(5,10,0,30),(6,11,0,30);

INSERT INTO premium_tatkal_rules(class_id,dynamic_pricing,min_markup_percent,max_markup_percent) VALUES
(2,TRUE,30,100),(3,TRUE,30,100),(4,TRUE,30,100),(5,TRUE,30,100);

INSERT INTO fare_components(component_code,component_name,calculation_type,value,is_refundable) VALUES
('GST','GST','PERCENT',5,TRUE),
('CONV','Convenience Fee','FIXED',20,FALSE),
('RES','Reservation Charge','FIXED',40,TRUE),
('SUPERFAST','Superfast Charge','FIXED',45,FALSE);

INSERT INTO refund_policies(min_hours_before_departure,max_hours_before_departure,refund_percent,cancellation_charge_percent,applicable_status) VALUES
(48,NULL,75,25,'CONFIRMED'),
(12,48,50,50,'CONFIRMED'),
(4,12,25,75,'CONFIRMED'),
(0,4,0,100,'CONFIRMED'),
(0,NULL,100,0,'WAITLISTED'),
(0,NULL,100,0,'RAC');

INSERT INTO agents(agent_code,agent_name,agent_type,commission_percent) VALUES
('ONLINE','IRCTC Online','ONLINE',0),
('NDLS-C3','New Delhi Counter 3','COUNTER',0),
('STA001','Sharma Travel Agency','AGENT',2.5);

INSERT INTO payment_gateways(gateway_code,gateway_name) VALUES
('PG_UPI','UPI Gateway'),('PG_CARD','Card Gateway'),('PG_NET','Net Banking Gateway');

INSERT INTO support_categories(category_name) VALUES
('Booking'),('Cancellation'),('Refund'),('Payment'),('PNR'),('Train Running'),
('Catering'),('Hotel'),('Tourism'),('Parcel'),('TTE'),('Other');

INSERT INTO system_settings(setting_key,setting_value,value_type,description) VALUES
('MAX_PASSENGERS_PER_PNR','6','INT','Maximum passengers per booking'),
('BOOKING_ADVANCE_DAYS','60','INT','Advance booking window for project'),
('CHART_PREPARATION_HOURS','4','INT','Hours before departure for final chart'),
('DEFAULT_CURRENCY','INR','STRING','Currency'),
('ENABLE_AUTO_UPGRADE','true','BOOLEAN','Allow automatic class upgrade');

-- ============================================================================
-- 24. USERS / PASSENGERS / STAFF
-- ============================================================================

INSERT INTO users(
    username,full_name,email,phone,password_hash,gender,date_of_birth,
    email_verified,phone_verified
) VALUES
('rahul95','Rahul Sharma','rahul@example.com','9876543210','hash_demo_1','M','1995-04-12',TRUE,TRUE),
('priya98','Priya Verma','priya@example.com','9876543211','hash_demo_2','F','1998-09-23',TRUE,TRUE),
('suresh58','Suresh Rao','suresh@example.com','9876543212','hash_demo_3','M','1958-01-15',TRUE,TRUE),
('anjali01','Anjali Nair','anjali@example.com','9876543213','hash_demo_4','F','2001-06-30',TRUE,TRUE);

INSERT INTO user_kyc(user_id,id_type,id_number,verification_status,verified_at) VALUES
(1,'AADHAAR','XXXX-XXXX-9012','VERIFIED',NOW()),
(2,'PAN','ABCDE1234F','VERIFIED',NOW()),
(3,'AADHAAR','XXXX-XXXX-0123','VERIFIED',NOW()),
(4,'VOTER_ID','XY1234567','VERIFIED',NOW());

INSERT INTO passenger_master(user_id,passenger_name,date_of_birth,age_at_creation,gender,berth_preference) VALUES
(1,'Rahul Sharma','1995-04-12',31,'M','LOWER'),
(1,'Amit Kumar','1997-03-21',29,'M','NO_PREFERENCE'),
(2,'Priya Verma','1998-09-23',27,'F','LOWER'),
(3,'Suresh Rao','1958-01-15',68,'M','LOWER'),
(4,'Anjali Nair','2001-06-30',25,'F','NO_PREFERENCE');

INSERT INTO wallets(user_id,balance) VALUES
(1,1000),(2,500),(3,1500),(4,750);

INSERT INTO notification_preferences(user_id) VALUES(1),(2),(3),(4);

INSERT INTO staff_users(employee_code,staff_name,email,phone,role,station_id) VALUES
('ADM001','System Administrator','admin@rail.example','9000000001','SUPER_ADMIN',1),
('TTE001','Rajesh TTE','tte@rail.example','9000000002','TTE',1),
('FIN001','Finance Officer','finance@rail.example','9000000003','FINANCE',1),
('SUP001','Support Officer','support@rail.example','9000000004','SUPPORT',1),
('OPS001','Operations Officer','ops@rail.example','9000000005','OPERATIONS',2);

-- ============================================================================
-- 25. ROUTES
-- ============================================================================

INSERT INTO train_routes(
    train_id,station_id,stop_number,arrival_time,departure_time,
    distance_from_source_km,halt_minutes,platform_number
) VALUES
(1,2,1,NULL,'17:00:00',0,0,'5'),
(1,7,2,'23:10:00','23:15:00',837,5,'2'),
(1,6,3,'03:20:00','03:25:00',1040,5,'1'),
(1,1,4,'08:35:00',NULL,1384,0,'1'),
(2,3,1,NULL,'16:55:00',0,0,'9'),
(2,6,2,'02:00:00','02:05:00',145,5,'1'),
(2,1,3,'10:00:00',NULL,1447,0,'2'),
(3,1,1,NULL,'06:30:00',0,0,'5'),
(3,6,2,'13:30:00','13:35:00',705,5,'2'),
(3,7,3,'20:00:00','20:10:00',1085,10,'1'),
(3,4,4,'06:30:00',NULL,2194,0,'10'),
(4,1,1,NULL,'06:00:00',0,0,'1'),
(4,6,2,'11:10:00','11:15:00',708,5,'2'),
(5,4,1,NULL,'21:15:00',0,0,'4'),
(5,5,2,'06:00:00',NULL,362,0,'1'),
(6,8,1,NULL,'17:30:00',0,0,'3'),
(6,10,2,'21:00:00','21:05:00',275,5,'2'),
(6,2,3,'09:00:00',NULL,1150,0,'6');

-- ============================================================================
-- 26. TRAIN CLASS / COACH / SEAT MASTER
-- ============================================================================

INSERT INTO train_classes(train_id,class_id,total_seats) VALUES
(1,2,96),(1,3,128),(1,4,144),
(2,2,96),(2,3,128),(2,4,144),
(3,3,128),(3,4,144),
(4,3,64),(4,5,156),
(5,3,64),(5,4,144),
(6,2,48),(6,3,64),(6,4,144);

INSERT INTO train_coaches(train_id,class_id,coach_type_id,coach_number,position_order,total_berths) VALUES
(1,2,3,'A1',1,48),(1,2,3,'A2',2,48),
(1,3,2,'B1',3,64),(1,3,2,'B2',4,64),
(1,4,1,'S1',5,72),(1,4,1,'S2',6,72),
(2,2,3,'A1',1,48),(2,2,3,'A2',2,48),
(2,3,2,'B1',3,64),(2,3,2,'B2',4,64),
(2,4,1,'S1',5,72),(2,4,1,'S2',6,72),
(3,3,2,'B1',1,64),(3,3,2,'B2',2,64),
(3,4,1,'S1',3,72),(3,4,1,'S2',4,72),
(4,3,2,'B1',1,64),(4,5,5,'C1',2,78),
(5,3,2,'B1',1,64),(5,4,1,'S1',2,72),(5,4,1,'S2',3,72),
(6,2,3,'A1',1,48),(6,3,2,'B1',2,64),(6,4,1,'S1',3,72),(6,4,1,'S2',4,72);

CALL sp_generate_seats(1,48);
CALL sp_generate_seats(2,48);
CALL sp_generate_seats(3,64);
CALL sp_generate_seats(4,64);
CALL sp_generate_seats(5,72);
CALL sp_generate_seats(6,72);
CALL sp_generate_seats(7,48);
CALL sp_generate_seats(8,48);
CALL sp_generate_seats(9,64);
CALL sp_generate_seats(10,64);
CALL sp_generate_seats(11,72);
CALL sp_generate_seats(12,72);
CALL sp_generate_seats(13,64);
CALL sp_generate_seats(14,64);
CALL sp_generate_seats(15,72);
CALL sp_generate_seats(16,72);
CALL sp_generate_seats(17,64);
CALL sp_generate_seats(18,78);
CALL sp_generate_seats(19,64);
CALL sp_generate_seats(20,72);
CALL sp_generate_seats(21,72);
CALL sp_generate_seats(22,48);
CALL sp_generate_seats(23,64);
CALL sp_generate_seats(24,72);
CALL sp_generate_seats(25,72);

-- Mark some side-lower berths as RAC pool candidates.
UPDATE seats
SET is_rac_seat=TRUE
WHERE berth_type='SIDE_LOWER'
  AND seat_id IN(
      SELECT seat_id FROM(
          SELECT s.seat_id
          FROM seats s
          JOIN train_coaches tc ON tc.coach_id=s.coach_id
          WHERE tc.train_id IN(1,2,3,4,5,6)
          ORDER BY s.seat_id
      ) x
  );

-- ============================================================================
-- 27. RAC POOLS
-- ============================================================================

INSERT INTO rac_pools(train_id,class_id,journey_date,rac_capacity,slots_used) VALUES
(1,4,'2026-09-15',10,0),
(1,3,'2026-09-15',8,0),
(1,2,'2026-09-15',6,0),
(2,4,'2026-09-16',10,0),
(3,4,'2026-09-17',10,0),
(4,5,'2026-09-18',8,0);

-- ============================================================================
-- 28. SERVICE SAMPLE DATA
-- ============================================================================

INSERT INTO insurance_plans(plan_name,premium,coverage_amount,terms) VALUES
('Rail Travel Basic',1.00,1000000,'Basic accidental coverage'),
('Rail Travel Plus',5.00,2500000,'Enhanced travel coverage');

INSERT INTO catering_vendors(vendor_name,station_id,phone) VALUES
('Mumbai Rail Catering',2,'9100000001'),
('Nagpur Rail Foods',7,'9100000002'),
('Delhi Rail Catering',1,'9100000003');

INSERT INTO catering_menu(vendor_id,item_name,description,food_type,price) VALUES
(1,'Veg Thali','Rice, dal, vegetables and roti','VEG',150),
(1,'Jain Thali','Jain meal','JAIN',180),
(2,'Veg Sandwich','Fresh vegetable sandwich','VEG',90),
(3,'Tea','Hot tea','BEVERAGE',30);

INSERT INTO cab_providers(provider_name,phone) VALUES
('RailCab Services','9200000001'),('Station Taxi Network','9200000002');

INSERT INTO hotels(hotel_name,city,station_id,address,star_rating,phone) VALUES
('Railway Residency Delhi','Delhi',1,'Near New Delhi Railway Station',3.5,'9300000001'),
('Central Railway Hotel Mumbai','Mumbai',2,'Near Mumbai Central',4.0,'9300000002');

INSERT INTO hotel_room_types(hotel_id,room_type_name,max_guests,price_per_night,total_rooms) VALUES
(1,'Standard Room',2,1800,20),(1,'Deluxe Room',3,2600,10),
(2,'Standard Room',2,2200,25),(2,'Deluxe Room',3,3200,10);

INSERT INTO tourism_destinations(destination_name,city,state_id,description) VALUES
('Delhi Heritage','Delhi',1,'Historic Delhi sightseeing'),
('Mumbai Heritage','Mumbai',2,'Mumbai city and heritage tour'),
('Jaipur Heritage','Jaipur',7,'Forts, palaces and local culture');

INSERT INTO tour_packages(package_name,destination_id,duration_days,base_price,description) VALUES
('Delhi 3 Day Heritage',1,3,8500,'Delhi heritage package'),
('Mumbai 3 Day City Tour',2,3,9500,'Mumbai city package'),
('Jaipur 4 Day Royal Tour',3,4,12500,'Jaipur royal heritage package');

INSERT INTO tour_package_itinerary(package_id,day_number,title,details) VALUES
(1,1,'Old Delhi','Red Fort and Chandni Chowk'),
(1,2,'New Delhi','India Gate and central Delhi'),
(1,3,'Heritage','Qutub Minar and local sightseeing'),
(2,1,'South Mumbai','Gateway and Colaba'),
(2,2,'City Tour','Marine Drive and museums'),
(2,3,'Local Culture','Markets and heritage areas'),
(3,1,'Arrival','Jaipur local transfer'),
(3,2,'Forts','Amber Fort'),
(3,3,'Palaces','City Palace and Hawa Mahal'),
(3,4,'Departure','Local market and departure');

INSERT INTO parcel_types(type_name,base_rate_per_kg) VALUES
('Documents',50),('Personal Luggage',80),('Electronics',120),('Commercial Goods',100);

INSERT INTO coupons(
    coupon_code,description,discount_type,discount_value,max_discount,
    min_booking_amount,valid_from,valid_until,usage_limit,per_user_limit
) VALUES
('WELCOME100','Welcome offer','FIXED',100,100,500,'2026-01-01','2026-12-31',10000,1),
('RAIL10','10 percent travel discount','PERCENT',10,500,1000,'2026-01-01','2026-12-31',5000,2);

INSERT INTO cms_pages(page_slug,title,content,status) VALUES
('about','About Railway Booking','Project information page','PUBLISHED'),
('terms','Terms and Conditions','Sample project terms','PUBLISHED'),
('refund-policy','Refund Policy','Sample refund policy','PUBLISHED');

-- ============================================================================
-- 29. DEMO BOOKING FLOW
-- ============================================================================

CALL sp_create_booking(
    1,1,4,1,2,1,2,'2026-09-15',1,FALSE,FALSE,TRUE,
    'rahul@example.com','9876543210',692
);

-- Add passenger to PNR 1 (first generated demo PNR).
CALL sp_add_booking_passenger(
    1,1,'Rahul Sharma','1995-04-12',31,'M','LOWER',NULL
);

INSERT INTO payments(
    pnr,gateway_id,payment_reference,gateway_reference,amount,
    payment_mode,payment_status
)
VALUES(1,1,'PAY-DEMO-001','GW-DEMO-001',692,'UPI','INITIATED');

CALL sp_confirm_payment(1);
CALL sp_allocate_confirmed_seat(1,'2026-09-15',1,4);

INSERT INTO invoices(
    pnr,invoice_number,subtotal,tax_amount,discount_amount,total_amount
)
VALUES(1,'INV-2026-000001',652,40,0,692);

INSERT INTO invoice_items(invoice_id,item_type,description,quantity,unit_price,amount) VALUES
(1,'FARE','Rail journey fare',1,652,652),
(1,'TAX','Taxes and charges',1,40,40);

INSERT INTO notifications(
    user_id,notification_type,channel,title,message,reference_type,reference_id,status
)
VALUES(
    1,'BOOKING','IN_APP','Booking Confirmed',
    'Your booking has been confirmed.','PNR','1','SENT'
);

INSERT INTO live_train_runs(
    train_id,journey_date,current_station_id,next_station_id,status,delay_minutes
)
VALUES(1,'2026-09-15',7,6,'DELAYED',10);

INSERT INTO live_station_events(
    live_run_id,station_id,scheduled_arrival,actual_arrival,
    scheduled_departure,actual_departure,platform_number,delay_minutes
)
VALUES(1,7,'23:10:00','2026-09-15 23:20:00','23:15:00','2026-09-15 23:25:00','2',10);

-- ============================================================================
-- 30. DEMO SERVICES
-- ============================================================================

INSERT INTO travel_insurance(
    pnr,insurance_plan_id,nominee_name,nominee_phone,premium_amount,coverage_amount
)
VALUES(1,1,'Family Member','9999999999',1,1000000);

INSERT INTO catering_orders(
    pnr,vendor_id,delivery_station_id,total_amount
)
VALUES(1,2,7,180);

INSERT INTO catering_order_items(
    catering_order_id,menu_item_id,quantity,unit_price,amount
)
VALUES(1,2,1,180,180);

INSERT INTO assistance_requests(
    pnr,station_id,assistance_type,scheduled_time,remarks
)
VALUES(1,1,'WHEELCHAIR','2026-09-15 08:00:00','Demo assistance request');

INSERT INTO cab_bookings(
    user_id,pnr,provider_id,pickup_station_id,drop_address,cab_type,fare
)
VALUES(1,1,1,1,'Connaught Place, Delhi','Sedan',450);

INSERT INTO hotel_bookings(
    user_id,pnr,room_type_id,check_in,check_out,guests,total_amount
)
VALUES(1,1,1,'2026-09-15','2026-09-17',2,3600);

INSERT INTO parcel_bookings(
    parcel_number,sender_name,sender_phone,receiver_name,receiver_phone,
    source_station_id,destination_station_id,parcel_type_id,weight_kg,
    declared_value,freight_amount,insurance_amount
)
VALUES(
    'RRV4DEMO0001','Rahul Sharma','9876543210',
    'Amit Kumar','9888888888',2,1,1,2.5,5000,125,10
);

INSERT INTO parcel_tracking(parcel_booking_id,station_id,status,remarks)
VALUES(1,2,'RECEIVED','Parcel received at source station');

INSERT INTO support_tickets(
    ticket_number,user_id,pnr,category_id,subject,description,priority
)
VALUES(
    'TKT-2026-000001',1,1,1,
    'Demo booking support','Please verify booking details','MEDIUM'
);

INSERT INTO train_reviews(
    user_id,train_id,pnr,rating,cleanliness_rating,punctuality_rating,
    staff_rating,comment
)
VALUES(1,1,1,5,5,4,5,'Good journey');

-- ============================================================================
-- 31. EXAMPLE OPERATIONAL COMMANDS
-- ============================================================================

-- Search:
-- CALL sp_search_trains('BCT','NDLS','2026-09-15');

-- Availability:
-- CALL sp_availability(1,4,1,'2026-09-15');

-- PNR:
-- CALL sp_pnr_enquiry(1);

-- Boarding point:
-- CALL sp_change_boarding_point(1,7,1);

-- TDR:
-- CALL sp_file_tdr(1,'TRAIN_LATE','Train was delayed in the journey.');

-- Cancellation:
-- CALL sp_cancel_booking(1,1,'Demo cancellation');

-- ============================================================================
-- 32. FINAL REPORT QUERIES
-- ============================================================================

SELECT COUNT(*) AS total_users FROM users;
SELECT COUNT(*) AS total_stations FROM stations;
SELECT COUNT(*) AS total_trains FROM trains;
SELECT COUNT(*) AS total_coaches FROM train_coaches;
SELECT COUNT(*) AS total_seats FROM seats;
SELECT COUNT(*) AS total_bookings FROM bookings;
SELECT COUNT(*) AS total_passengers FROM booking_passengers;
SELECT COUNT(*) AS total_support_tickets FROM support_tickets;

SET FOREIGN_KEY_CHECKS=1;

-- ============================================================================
-- END OF IRCTC MEGA COMPLETE v4
-- ============================================================================


-- ============================================================================
-- IRCTC MEGA COMPLETE v5 PRODUCTION EXTENSION
-- Purpose: production-oriented functional model for an IRCTC-style platform.
-- This extends the existing academic schema; it is NOT IRCTC's proprietary schema.
-- Current IRCTC public service areas used as functional inspiration:
-- E-ticketing, Bus, Flights, Hotels, Tour Packages, Lounge, Ferry,
-- Retiring Room and e-Catering.
-- ============================================================================

USE irctc_mega_production_v5;
SET FOREIGN_KEY_CHECKS=0;

-- ============================================================================
-- 33. IDENTITY / RBAC / SECURITY HARDENING
-- ============================================================================

CREATE TABLE IF NOT EXISTS roles (
    role_id INT AUTO_INCREMENT PRIMARY KEY,
    role_code VARCHAR(40) NOT NULL UNIQUE,
    role_name VARCHAR(100) NOT NULL,
    description VARCHAR(500),
    is_system_role BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS permissions (
    permission_id INT AUTO_INCREMENT PRIMARY KEY,
    permission_code VARCHAR(100) NOT NULL UNIQUE,
    permission_name VARCHAR(150) NOT NULL,
    module_name VARCHAR(100) NOT NULL,
    description VARCHAR(500),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS role_permissions (
    role_id INT NOT NULL,
    permission_id INT NOT NULL,
    PRIMARY KEY(role_id,permission_id),
    FOREIGN KEY(role_id) REFERENCES roles(role_id) ON DELETE CASCADE,
    FOREIGN KEY(permission_id) REFERENCES permissions(permission_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS staff_role_assignments (
    staff_id BIGINT NOT NULL,
    role_id INT NOT NULL,
    assigned_by BIGINT,
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY(staff_id,role_id),
    FOREIGN KEY(staff_id) REFERENCES staff_users(staff_id) ON DELETE CASCADE,
    FOREIGN KEY(role_id) REFERENCES roles(role_id),
    FOREIGN KEY(assigned_by) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS user_consents (
    consent_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    consent_type ENUM('TERMS','PRIVACY','MARKETING','TRAVEL_INSURANCE','COOKIES','DATA_PROCESSING') NOT NULL,
    consent_version VARCHAR(40) NOT NULL,
    granted BOOLEAN NOT NULL,
    granted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    revoked_at DATETIME,
    ip_address VARCHAR(45),
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    INDEX idx_consent_user_type(user_id,consent_type)
);

CREATE TABLE IF NOT EXISTS password_history (
    password_history_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS trusted_login_factors (
    factor_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    factor_type ENUM('TOTP','SMS','EMAIL','PASSKEY','RECOVERY_CODE') NOT NULL,
    factor_secret_hash VARCHAR(255),
    label VARCHAR(100),
    is_primary BOOLEAN DEFAULT FALSE,
    is_verified BOOLEAN DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    last_used_at DATETIME,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS api_idempotency_keys (
    idempotency_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT,
    endpoint VARCHAR(300) NOT NULL,
    idempotency_key VARCHAR(150) NOT NULL,
    request_hash VARCHAR(128) NOT NULL,
    response_code INT,
    response_body JSON,
    status ENUM('PROCESSING','COMPLETED','FAILED') DEFAULT 'PROCESSING',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME,
    UNIQUE(endpoint,idempotency_key),
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS rate_limit_events (
    rate_event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT,
    ip_address VARCHAR(45),
    route_key VARCHAR(150) NOT NULL,
    event_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    allowed BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    INDEX idx_rate_route_time(route_key,event_time)
);

-- ============================================================================
-- 34. STATION FACILITIES / ACCESSIBILITY / RETIRING ROOM / LOUNGE
-- ============================================================================

CREATE TABLE IF NOT EXISTS station_amenities (
    amenity_id INT AUTO_INCREMENT PRIMARY KEY,
    amenity_code VARCHAR(50) UNIQUE NOT NULL,
    amenity_name VARCHAR(120) NOT NULL,
    description VARCHAR(500),
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS station_amenity_map (
    station_id INT NOT NULL,
    amenity_id INT NOT NULL,
    availability_status ENUM('AVAILABLE','TEMPORARILY_UNAVAILABLE','CLOSED') DEFAULT 'AVAILABLE',
    operating_hours VARCHAR(100),
    notes VARCHAR(500),
    PRIMARY KEY(station_id,amenity_id),
    FOREIGN KEY(station_id) REFERENCES stations(station_id) ON DELETE CASCADE,
    FOREIGN KEY(amenity_id) REFERENCES station_amenities(amenity_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS retiring_room_properties (
    property_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    station_id INT NOT NULL,
    property_name VARCHAR(180) NOT NULL,
    address VARCHAR(500),
    check_in_time TIME,
    check_out_time TIME,
    contact_phone VARCHAR(20),
    status ENUM('ACTIVE','INACTIVE','MAINTENANCE') DEFAULT 'ACTIVE',
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE IF NOT EXISTS retiring_room_types (
    room_type_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    property_id BIGINT NOT NULL,
    room_type_name VARCHAR(100) NOT NULL,
    occupancy INT NOT NULL,
    ac BOOLEAN DEFAULT FALSE,
    hourly_rate DECIMAL(12,2),
    daily_rate DECIMAL(12,2),
    total_units INT NOT NULL,
    FOREIGN KEY(property_id) REFERENCES retiring_room_properties(property_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS retiring_room_bookings (
    retiring_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    pnr BIGINT,
    room_type_id BIGINT NOT NULL,
    check_in DATETIME NOT NULL,
    check_out DATETIME NOT NULL,
    guests INT NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    status ENUM('HELD','BOOKED','CHECKED_IN','CHECKED_OUT','CANCELLED','NO_SHOW') DEFAULT 'BOOKED',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL,
    FOREIGN KEY(room_type_id) REFERENCES retiring_room_types(room_type_id)
);

CREATE TABLE IF NOT EXISTS lounges (
    lounge_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    station_id INT NOT NULL,
    lounge_name VARCHAR(150) NOT NULL,
    lounge_type ENUM('EXECUTIVE','PREMIUM','PAID','FREE','OTHER') DEFAULT 'PAID',
    capacity INT NOT NULL,
    price_per_hour DECIMAL(10,2) NOT NULL,
    amenities VARCHAR(1000),
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE IF NOT EXISTS lounge_bookings (
    lounge_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    pnr BIGINT,
    lounge_id BIGINT NOT NULL,
    start_time DATETIME NOT NULL,
    end_time DATETIME NOT NULL,
    guests INT NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    status ENUM('BOOKED','CHECKED_IN','COMPLETED','CANCELLED','NO_SHOW') DEFAULT 'BOOKED',
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL,
    FOREIGN KEY(lounge_id) REFERENCES lounges(lounge_id)
);

-- ============================================================================
-- 35. TRAIN INVENTORY / SCHEDULE / CURRENT BOOKING / NO-SEAT-BOOKING
-- ============================================================================

CREATE TABLE IF NOT EXISTS train_journey_instances (
    journey_instance_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    journey_date DATE NOT NULL,
    scheduled_departure DATETIME,
    scheduled_arrival DATETIME,
    actual_departure DATETIME,
    actual_arrival DATETIME,
    operating_status ENUM('SCHEDULED','RUNNING','ARRIVED','CANCELLED','SHORT_TERMINATED','DIVERTED') DEFAULT 'SCHEDULED',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    UNIQUE(train_id,journey_date)
);

CREATE TABLE IF NOT EXISTS journey_coach_instances (
    journey_coach_instance_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    journey_instance_id BIGINT NOT NULL,
    coach_id INT,
    coach_number VARCHAR(10) NOT NULL,
    class_id INT NOT NULL,
    total_berths INT NOT NULL,
    status ENUM('ACTIVE','REMOVED','ADDED','MAINTENANCE') DEFAULT 'ACTIVE',
    FOREIGN KEY(journey_instance_id) REFERENCES train_journey_instances(journey_instance_id) ON DELETE CASCADE,
    FOREIGN KEY(coach_id) REFERENCES train_coaches(coach_id) ON DELETE SET NULL,
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    UNIQUE(journey_instance_id,coach_number)
);

CREATE TABLE IF NOT EXISTS journey_seat_inventory (
    journey_seat_inventory_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    journey_instance_id BIGINT NOT NULL,
    seat_id BIGINT,
    journey_coach_instance_id BIGINT,
    seat_number VARCHAR(20) NOT NULL,
    berth_type VARCHAR(30),
    inventory_status ENUM('AVAILABLE','HELD','BOOKED','RAC','BLOCKED','RELEASED') DEFAULT 'AVAILABLE',
    held_until DATETIME,
    booking_passenger_id BIGINT,
    FOREIGN KEY(journey_instance_id) REFERENCES train_journey_instances(journey_instance_id) ON DELETE CASCADE,
    FOREIGN KEY(seat_id) REFERENCES seats(seat_id) ON DELETE SET NULL,
    FOREIGN KEY(journey_coach_instance_id) REFERENCES journey_coach_instances(journey_coach_instance_id) ON DELETE SET NULL,
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id) ON DELETE SET NULL,
    UNIQUE(journey_instance_id,seat_number)
);

CREATE TABLE IF NOT EXISTS booking_holds (
    hold_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    hold_token VARCHAR(120) UNIQUE NOT NULL,
    user_id BIGINT NOT NULL,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    journey_date DATE NOT NULL,
    quota_id INT NOT NULL,
    passenger_count INT NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    expires_at DATETIME NOT NULL,
    status ENUM('ACTIVE','CONVERTED','EXPIRED','RELEASED') DEFAULT 'ACTIVE',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    FOREIGN KEY(quota_id) REFERENCES quota_types(quota_id),
    INDEX idx_hold_expiry(status,expires_at)
);

CREATE TABLE IF NOT EXISTS booking_hold_passengers (
    hold_passenger_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    hold_id BIGINT NOT NULL,
    passenger_name VARCHAR(120) NOT NULL,
    date_of_birth DATE,
    age INT,
    gender ENUM('M','F','O') NOT NULL,
    berth_preference ENUM('LOWER','MIDDLE','UPPER','SIDE_LOWER','SIDE_UPPER','NO_PREFERENCE') DEFAULT 'NO_PREFERENCE',
    coach_preference VARCHAR(10),
    nosb BOOLEAN DEFAULT FALSE,
    FOREIGN KEY(hold_id) REFERENCES booking_holds(hold_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS current_booking_windows (
    current_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    quota_id INT NOT NULL,
    journey_date DATE NOT NULL,
    opens_at DATETIME NOT NULL,
    closes_at DATETIME NOT NULL,
    available_seats INT DEFAULT 0,
    status ENUM('OPEN','CLOSED') DEFAULT 'OPEN',
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    FOREIGN KEY(quota_id) REFERENCES quota_types(quota_id),
    UNIQUE(train_id,class_id,quota_id,journey_date)
);

CREATE TABLE IF NOT EXISTS nosb_bookings (
    nosb_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    booking_passenger_id BIGINT NOT NULL,
    child_age INT NOT NULL,
    fare_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
    status ENUM('ACTIVE','CANCELLED') DEFAULT 'ACTIVE',
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE,
    FOREIGN KEY(booking_passenger_id) REFERENCES booking_passengers(booking_passenger_id) ON DELETE CASCADE
);

-- ============================================================================
-- 36. FARE ENGINE / DYNAMIC PRICING / PROMOTIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS fare_rules (
    fare_rule_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    class_id INT NOT NULL,
    quota_id INT,
    min_distance_km INT NOT NULL,
    max_distance_km INT,
    base_fare DECIMAL(12,2) NOT NULL,
    reservation_charge DECIMAL(10,2) DEFAULT 0,
    superfast_charge DECIMAL(10,2) DEFAULT 0,
    effective_from DATETIME NOT NULL,
    effective_until DATETIME,
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    FOREIGN KEY(quota_id) REFERENCES quota_types(quota_id),
    INDEX idx_fare_lookup(class_id,quota_id,min_distance_km,max_distance_km)
);

CREATE TABLE IF NOT EXISTS fare_season_rules (
    season_rule_id INT AUTO_INCREMENT PRIMARY KEY,
    season_code VARCHAR(40) UNIQUE NOT NULL,
    season_name VARCHAR(100) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    multiplier DECIMAL(8,4) NOT NULL DEFAULT 1.0000,
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS dynamic_fare_rules (
    dynamic_rule_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT,
    class_id INT NOT NULL,
    min_occupancy_percent DECIMAL(5,2) NOT NULL,
    max_occupancy_percent DECIMAL(5,2) NOT NULL,
    markup_percent DECIMAL(7,2) DEFAULT 0,
    cap_amount DECIMAL(12,2),
    effective_from DATETIME NOT NULL,
    effective_until DATETIME,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(train_id) REFERENCES trains(train_id) ON DELETE CASCADE,
    FOREIGN KEY(class_id) REFERENCES classes(class_id)
);

CREATE TABLE IF NOT EXISTS fare_quotes (
    quote_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    quote_token VARCHAR(120) UNIQUE NOT NULL,
    user_id BIGINT,
    train_id INT NOT NULL,
    class_id INT NOT NULL,
    quota_id INT NOT NULL,
    journey_date DATE NOT NULL,
    passenger_count INT NOT NULL,
    base_fare DECIMAL(12,2) NOT NULL,
    reservation_charge DECIMAL(12,2) DEFAULT 0,
    superfast_charge DECIMAL(12,2) DEFAULT 0,
    tatkal_charge DECIMAL(12,2) DEFAULT 0,
    dynamic_markup DECIMAL(12,2) DEFAULT 0,
    tax_amount DECIMAL(12,2) DEFAULT 0,
    discount_amount DECIMAL(12,2) DEFAULT 0,
    convenience_fee DECIMAL(12,2) DEFAULT 0,
    total_amount DECIMAL(12,2) NOT NULL,
    expires_at DATETIME NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    FOREIGN KEY(train_id) REFERENCES trains(train_id),
    FOREIGN KEY(class_id) REFERENCES classes(class_id),
    FOREIGN KEY(quota_id) REFERENCES quota_types(quota_id),
    INDEX idx_quote_expiry(expires_at)
);

CREATE TABLE IF NOT EXISTS promotion_campaigns (
    campaign_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    campaign_code VARCHAR(60) UNIQUE NOT NULL,
    campaign_name VARCHAR(180) NOT NULL,
    service_type ENUM('TRAIN','BUS','FLIGHT','HOTEL','TOUR','CATERING','ALL') NOT NULL,
    description VARCHAR(1000),
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    budget DECIMAL(14,2),
    status ENUM('DRAFT','ACTIVE','PAUSED','ENDED') DEFAULT 'DRAFT'
);

-- ============================================================================
-- 37. REWARDS / LOYALTY / REFERRALS
-- ============================================================================

CREATE TABLE IF NOT EXISTS loyalty_accounts (
    loyalty_account_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    points_balance BIGINT NOT NULL DEFAULT 0,
    lifetime_points BIGINT NOT NULL DEFAULT 0,
    tier ENUM('STANDARD','SILVER','GOLD','PLATINUM') DEFAULT 'STANDARD',
    status ENUM('ACTIVE','BLOCKED') DEFAULT 'ACTIVE',
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS loyalty_transactions (
    loyalty_transaction_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    loyalty_account_id BIGINT NOT NULL,
    transaction_type ENUM('EARN','REDEEM','EXPIRE','REVERSAL','BONUS') NOT NULL,
    points BIGINT NOT NULL,
    reference_type VARCHAR(60),
    reference_id VARCHAR(100),
    description VARCHAR(500),
    balance_after BIGINT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(loyalty_account_id) REFERENCES loyalty_accounts(loyalty_account_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS referral_codes (
    referral_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    referral_code VARCHAR(30) UNIQUE NOT NULL,
    reward_points BIGINT DEFAULT 0,
    max_uses INT DEFAULT 0,
    used_count INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS referral_usages (
    referral_usage_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    referral_id BIGINT NOT NULL,
    referred_user_id BIGINT NOT NULL,
    reward_status ENUM('PENDING','CREDITED','REVERSED') DEFAULT 'PENDING',
    used_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(referral_id) REFERENCES referral_codes(referral_id) ON DELETE CASCADE,
    FOREIGN KEY(referred_user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    UNIQUE(referral_id,referred_user_id)
);

-- ============================================================================
-- 38. BUS BOOKING
-- ============================================================================

CREATE TABLE IF NOT EXISTS bus_operators (
    bus_operator_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    operator_code VARCHAR(40) UNIQUE NOT NULL,
    operator_name VARCHAR(180) NOT NULL,
    support_phone VARCHAR(30),
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE IF NOT EXISTS bus_routes (
    bus_route_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    operator_id BIGINT NOT NULL,
    source_city VARCHAR(120) NOT NULL,
    destination_city VARCHAR(120) NOT NULL,
    distance_km INT,
    duration_minutes INT,
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE',
    FOREIGN KEY(operator_id) REFERENCES bus_operators(bus_operator_id)
);

CREATE TABLE IF NOT EXISTS bus_services (
    bus_service_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    bus_route_id BIGINT NOT NULL,
    service_number VARCHAR(40) UNIQUE NOT NULL,
    bus_name VARCHAR(180) NOT NULL,
    bus_type ENUM('SEATER','SLEEPER','AC_SEATER','AC_SLEEPER','VOLVO','ELECTRIC','OTHER') NOT NULL,
    departure_time TIME NOT NULL,
    arrival_time TIME NOT NULL,
    total_seats INT NOT NULL,
    running_days VARCHAR(50),
    status ENUM('ACTIVE','SUSPENDED','CANCELLED') DEFAULT 'ACTIVE',
    FOREIGN KEY(bus_route_id) REFERENCES bus_routes(bus_route_id)
);

CREATE TABLE IF NOT EXISTS bus_seats (
    bus_seat_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    bus_service_id BIGINT NOT NULL,
    seat_number VARCHAR(20) NOT NULL,
    seat_type ENUM('SEATER','SLEEPER','LOWER','UPPER') DEFAULT 'SEATER',
    is_female_reserved BOOLEAN DEFAULT FALSE,
    status ENUM('ACTIVE','BLOCKED') DEFAULT 'ACTIVE',
    FOREIGN KEY(bus_service_id) REFERENCES bus_services(bus_service_id),
    UNIQUE(bus_service_id,seat_number)
);

CREATE TABLE IF NOT EXISTS bus_bookings (
    bus_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    bus_service_id BIGINT NOT NULL,
    journey_date DATE NOT NULL,
    source_city VARCHAR(120) NOT NULL,
    destination_city VARCHAR(120) NOT NULL,
    contact_email VARCHAR(150),
    contact_phone VARCHAR(20),
    total_passengers INT NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    booking_status ENUM('PAYMENT_PENDING','CONFIRMED','CANCELLED','FAILED','PARTIALLY_CANCELLED') DEFAULT 'PAYMENT_PENDING',
    booking_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(bus_service_id) REFERENCES bus_services(bus_service_id)
);

CREATE TABLE IF NOT EXISTS bus_booking_passengers (
    bus_booking_passenger_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    bus_booking_id BIGINT NOT NULL,
    passenger_name VARCHAR(120) NOT NULL,
    age INT,
    gender ENUM('M','F','O') NOT NULL,
    bus_seat_id BIGINT,
    fare DECIMAL(12,2) NOT NULL,
    status ENUM('CONFIRMED','CANCELLED') DEFAULT 'CONFIRMED',
    FOREIGN KEY(bus_booking_id) REFERENCES bus_bookings(bus_booking_id) ON DELETE CASCADE,
    FOREIGN KEY(bus_seat_id) REFERENCES bus_seats(bus_seat_id)
);

-- ============================================================================
-- 39. FLIGHT BOOKING
-- ============================================================================

CREATE TABLE IF NOT EXISTS airlines (
    airline_id INT AUTO_INCREMENT PRIMARY KEY,
    airline_code VARCHAR(10) UNIQUE NOT NULL,
    airline_name VARCHAR(150) NOT NULL,
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE IF NOT EXISTS airports (
    airport_id INT AUTO_INCREMENT PRIMARY KEY,
    airport_code VARCHAR(10) UNIQUE NOT NULL,
    airport_name VARCHAR(180) NOT NULL,
    city VARCHAR(120) NOT NULL,
    country VARCHAR(100) DEFAULT 'India',
    timezone VARCHAR(60) DEFAULT 'Asia/Kolkata',
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE IF NOT EXISTS flights (
    flight_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    airline_id INT NOT NULL,
    flight_number VARCHAR(30) NOT NULL,
    origin_airport_id INT NOT NULL,
    destination_airport_id INT NOT NULL,
    departure_time DATETIME NOT NULL,
    arrival_time DATETIME NOT NULL,
    duration_minutes INT,
    status ENUM('SCHEDULED','DELAYED','CANCELLED','DEPARTED','ARRIVED') DEFAULT 'SCHEDULED',
    FOREIGN KEY(airline_id) REFERENCES airlines(airline_id),
    FOREIGN KEY(origin_airport_id) REFERENCES airports(airport_id),
    FOREIGN KEY(destination_airport_id) REFERENCES airports(airport_id),
    UNIQUE(flight_number,departure_time)
);

CREATE TABLE IF NOT EXISTS flight_fares (
    flight_fare_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    flight_id BIGINT NOT NULL,
    fare_brand VARCHAR(100),
    cabin_class ENUM('ECONOMY','PREMIUM_ECONOMY','BUSINESS','FIRST') NOT NULL,
    refundable BOOLEAN DEFAULT FALSE,
    baggage_kg INT DEFAULT 15,
    base_fare DECIMAL(12,2) NOT NULL,
    taxes DECIMAL(12,2) DEFAULT 0,
    seats_available INT NOT NULL,
    FOREIGN KEY(flight_id) REFERENCES flights(flight_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS flight_bookings (
    flight_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    booking_reference VARCHAR(30) UNIQUE NOT NULL,
    flight_fare_id BIGINT NOT NULL,
    total_passengers INT NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    status ENUM('PAYMENT_PENDING','CONFIRMED','CANCELLED','REFUNDED','FAILED') DEFAULT 'PAYMENT_PENDING',
    booked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(flight_fare_id) REFERENCES flight_fares(flight_fare_id)
);

CREATE TABLE IF NOT EXISTS flight_booking_passengers (
    flight_booking_passenger_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    flight_booking_id BIGINT NOT NULL,
    passenger_name VARCHAR(120) NOT NULL,
    date_of_birth DATE,
    gender ENUM('M','F','O') NOT NULL,
    passport_number VARCHAR(30),
    seat_number VARCHAR(10),
    meal_preference VARCHAR(60),
    FOREIGN KEY(flight_booking_id) REFERENCES flight_bookings(flight_booking_id) ON DELETE CASCADE
);

-- ============================================================================
-- 40. FERRY / WATER TRANSPORT
-- ============================================================================

CREATE TABLE IF NOT EXISTS ferry_operators (
    ferry_operator_id INT AUTO_INCREMENT PRIMARY KEY,
    operator_name VARCHAR(150) NOT NULL,
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE IF NOT EXISTS ferry_routes (
    ferry_route_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    operator_id INT NOT NULL,
    source_port VARCHAR(150) NOT NULL,
    destination_port VARCHAR(150) NOT NULL,
    duration_minutes INT,
    FOREIGN KEY(operator_id) REFERENCES ferry_operators(ferry_operator_id)
);

CREATE TABLE IF NOT EXISTS ferry_services (
    ferry_service_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ferry_route_id BIGINT NOT NULL,
    service_number VARCHAR(40) UNIQUE NOT NULL,
    service_date DATE NOT NULL,
    departure_time TIME NOT NULL,
    arrival_time TIME NOT NULL,
    capacity INT NOT NULL,
    fare DECIMAL(12,2) NOT NULL,
    status ENUM('OPEN','FULL','CANCELLED','COMPLETED') DEFAULT 'OPEN',
    FOREIGN KEY(ferry_route_id) REFERENCES ferry_routes(ferry_route_id)
);

CREATE TABLE IF NOT EXISTS ferry_bookings (
    ferry_booking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    ferry_service_id BIGINT NOT NULL,
    passengers INT NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    status ENUM('PAYMENT_PENDING','CONFIRMED','CANCELLED','REFUNDED') DEFAULT 'PAYMENT_PENDING',
    booking_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(ferry_service_id) REFERENCES ferry_services(ferry_service_id)
);

-- ============================================================================
-- 41. E-CATERING PRODUCTION FEATURES
-- ============================================================================

CREATE TABLE IF NOT EXISTS catering_station_slots (
    slot_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    vendor_id BIGINT NOT NULL,
    station_id INT NOT NULL,
    slot_start TIME NOT NULL,
    slot_end TIME NOT NULL,
    max_orders INT DEFAULT 50,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(vendor_id) REFERENCES catering_vendors(vendor_id),
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE IF NOT EXISTS catering_delivery_tracking (
    catering_tracking_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    catering_order_id BIGINT NOT NULL,
    status ENUM('ORDERED','ACCEPTED','PREPARING','READY','HANDED_TO_DELIVERY','AT_STATION','DELIVERED','FAILED','CANCELLED') NOT NULL,
    station_id INT,
    delivery_code VARCHAR(20),
    remarks VARCHAR(500),
    event_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(catering_order_id) REFERENCES catering_orders(catering_order_id) ON DELETE CASCADE,
    FOREIGN KEY(station_id) REFERENCES stations(station_id)
);

CREATE TABLE IF NOT EXISTS catering_ratings (
    catering_rating_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    catering_order_id BIGINT NOT NULL UNIQUE,
    user_id BIGINT NOT NULL,
    food_rating INT NOT NULL CHECK(food_rating BETWEEN 1 AND 5),
    delivery_rating INT CHECK(delivery_rating BETWEEN 1 AND 5),
    comment VARCHAR(1000),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(catering_order_id) REFERENCES catering_orders(catering_order_id) ON DELETE CASCADE,
    FOREIGN KEY(user_id) REFERENCES users(user_id)
);

-- ============================================================================
-- 42. HOTEL INVENTORY / GUESTS
-- ============================================================================

CREATE TABLE IF NOT EXISTS hotel_room_inventory (
    hotel_inventory_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    room_type_id BIGINT NOT NULL,
    inventory_date DATE NOT NULL,
    rooms_total INT NOT NULL,
    rooms_sold INT DEFAULT 0,
    rooms_blocked INT DEFAULT 0,
    price_override DECIMAL(12,2),
    FOREIGN KEY(room_type_id) REFERENCES hotel_room_types(room_type_id) ON DELETE CASCADE,
    UNIQUE(room_type_id,inventory_date)
);

CREATE TABLE IF NOT EXISTS hotel_booking_guests (
    hotel_guest_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    hotel_booking_id BIGINT NOT NULL,
    guest_name VARCHAR(120) NOT NULL,
    age INT,
    gender ENUM('M','F','O'),
    id_type VARCHAR(40),
    id_number VARCHAR(80),
    FOREIGN KEY(hotel_booking_id) REFERENCES hotel_bookings(hotel_booking_id) ON DELETE CASCADE
);

-- ============================================================================
-- 43. TOURISM / BHARAT GAURAV / TOUR OPERATIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS tourism_operators (
    operator_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    operator_name VARCHAR(180) NOT NULL,
    phone VARCHAR(30),
    email VARCHAR(150),
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE IF NOT EXISTS tour_package_services (
    package_service_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    package_id BIGINT NOT NULL,
    service_type ENUM('TRAIN','HOTEL','BUS','MEAL','GUIDE','TRANSFER','SIGHTSEEING','INSURANCE','OTHER') NOT NULL,
    service_name VARCHAR(180) NOT NULL,
    amount DECIMAL(12,2) DEFAULT 0,
    included BOOLEAN DEFAULT TRUE,
    FOREIGN KEY(package_id) REFERENCES tour_packages(package_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS tour_booking_passengers (
    tour_booking_passenger_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    tour_booking_id BIGINT NOT NULL,
    passenger_name VARCHAR(120) NOT NULL,
    age INT,
    gender ENUM('M','F','O') NOT NULL,
    FOREIGN KEY(tour_booking_id) REFERENCES tour_bookings(tour_booking_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS tour_booking_payments (
    tour_payment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    tour_booking_id BIGINT NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    payment_status ENUM('PENDING','SUCCESS','FAILED','REFUNDED') DEFAULT 'PENDING',
    payment_reference VARCHAR(120) UNIQUE,
    paid_at DATETIME,
    FOREIGN KEY(tour_booking_id) REFERENCES tour_bookings(tour_booking_id) ON DELETE CASCADE
);

-- ============================================================================
-- 44. PARCEL PRODUCTION FEATURES
-- ============================================================================

CREATE TABLE IF NOT EXISTS parcel_items (
    parcel_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    parcel_booking_id BIGINT NOT NULL,
    description VARCHAR(300) NOT NULL,
    quantity INT DEFAULT 1,
    declared_value DECIMAL(14,2),
    FOREIGN KEY(parcel_booking_id) REFERENCES parcel_bookings(parcel_booking_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS parcel_status_events (
    parcel_status_event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    parcel_booking_id BIGINT NOT NULL,
    status VARCHAR(100) NOT NULL,
    station_id INT,
    scanned_by BIGINT,
    remarks VARCHAR(500),
    event_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(parcel_booking_id) REFERENCES parcel_bookings(parcel_booking_id) ON DELETE CASCADE,
    FOREIGN KEY(station_id) REFERENCES stations(station_id),
    FOREIGN KEY(scanned_by) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

-- ============================================================================
-- 45. DIGITAL TICKET / QR / DOCUMENTS
-- ============================================================================

CREATE TABLE IF NOT EXISTS travel_documents (
    document_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT,
    pnr BIGINT,
    document_type ENUM('ETICKET','INVOICE','REFUND_RECEIPT','BOARDING_PASS','BUS_TICKET','FLIGHT_TICKET','HOTEL_VOUCHER','TOUR_VOUCHER','OTHER') NOT NULL,
    document_number VARCHAR(120) UNIQUE NOT NULL,
    document_url VARCHAR(1000),
    document_hash VARCHAR(128),
    issued_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    status ENUM('ACTIVE','VOID','EXPIRED') DEFAULT 'ACTIVE',
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE SET NULL,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS qr_tokens (
    qr_token_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT,
    document_id BIGINT,
    token_hash VARCHAR(128) UNIQUE NOT NULL,
    issued_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    expires_at DATETIME,
    last_scanned_at DATETIME,
    status ENUM('ACTIVE','USED','REVOKED','EXPIRED') DEFAULT 'ACTIVE',
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE,
    FOREIGN KEY(document_id) REFERENCES travel_documents(document_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS qr_scan_events (
    qr_scan_event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    qr_token_id BIGINT NOT NULL,
    staff_id BIGINT,
    scan_method ENUM('TTE_DEVICE','GATE','COUNTER','APP','MANUAL') NOT NULL,
    result ENUM('SUCCESS','FAILED','MISMATCH','EXPIRED') NOT NULL,
    scanned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    ip_address VARCHAR(45),
    FOREIGN KEY(qr_token_id) REFERENCES qr_tokens(qr_token_id) ON DELETE CASCADE,
    FOREIGN KEY(staff_id) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

-- ============================================================================
-- 46. CUSTOMER COMMUNICATION / ANNOUNCEMENTS / SUBSCRIPTIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS announcement_campaigns (
    announcement_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    message VARCHAR(3000) NOT NULL,
    audience_type ENUM('ALL','TRAIN_PASSENGERS','STATION','USER_SEGMENT','STAFF') NOT NULL,
    station_id INT,
    train_id INT,
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    priority ENUM('LOW','NORMAL','HIGH','CRITICAL') DEFAULT 'NORMAL',
    status ENUM('DRAFT','SCHEDULED','LIVE','ENDED','CANCELLED') DEFAULT 'DRAFT',
    FOREIGN KEY(station_id) REFERENCES stations(station_id) ON DELETE SET NULL,
    FOREIGN KEY(train_id) REFERENCES trains(train_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS user_saved_searches (
    saved_search_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    source_station_id INT,
    destination_station_id INT,
    preferred_class_id INT,
    preferred_quota_id INT,
    days_of_week VARCHAR(50),
    alert_enabled BOOLEAN DEFAULT TRUE,
    last_notified_at DATETIME,
    FOREIGN KEY(user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY(source_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(destination_station_id) REFERENCES stations(station_id),
    FOREIGN KEY(preferred_class_id) REFERENCES classes(class_id),
    FOREIGN KEY(preferred_quota_id) REFERENCES quota_types(quota_id)
);

-- ============================================================================
-- 47. COMPLAINTS / DISPUTES / ESCALATION
-- ============================================================================

CREATE TABLE IF NOT EXISTS complaint_escalations (
    escalation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ticket_id BIGINT NOT NULL,
    from_staff_id BIGINT,
    to_staff_id BIGINT,
    reason VARCHAR(1000) NOT NULL,
    escalated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME,
    FOREIGN KEY(ticket_id) REFERENCES support_tickets(ticket_id) ON DELETE CASCADE,
    FOREIGN KEY(from_staff_id) REFERENCES staff_users(staff_id) ON DELETE SET NULL,
    FOREIGN KEY(to_staff_id) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS service_disputes (
    dispute_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    pnr BIGINT,
    service_type VARCHAR(50) NOT NULL,
    reference_id VARCHAR(100),
    dispute_reason VARCHAR(500) NOT NULL,
    amount_disputed DECIMAL(12,2) DEFAULT 0,
    status ENUM('OPEN','UNDER_REVIEW','RESOLVED','REJECTED') DEFAULT 'OPEN',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME,
    FOREIGN KEY(user_id) REFERENCES users(user_id),
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE SET NULL
);

-- ============================================================================
-- 48. FINANCE / LEDGER / GST / SETTLEMENT
-- ============================================================================

CREATE TABLE IF NOT EXISTS ledger_accounts (
    ledger_account_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    account_code VARCHAR(50) UNIQUE NOT NULL,
    account_name VARCHAR(150) NOT NULL,
    account_type ENUM('ASSET','LIABILITY','REVENUE','EXPENSE','EQUITY') NOT NULL,
    status ENUM('ACTIVE','INACTIVE') DEFAULT 'ACTIVE'
);

CREATE TABLE IF NOT EXISTS ledger_entries (
    ledger_entry_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ledger_account_id BIGINT NOT NULL,
    reference_type VARCHAR(60),
    reference_id VARCHAR(100),
    debit DECIMAL(14,2) DEFAULT 0,
    credit DECIMAL(14,2) DEFAULT 0,
    currency VARCHAR(10) DEFAULT 'INR',
    entry_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    narration VARCHAR(500),
    FOREIGN KEY(ledger_account_id) REFERENCES ledger_accounts(ledger_account_id),
    INDEX idx_ledger_reference(reference_type,reference_id)
);

CREATE TABLE IF NOT EXISTS tax_rates (
    tax_rate_id INT AUTO_INCREMENT PRIMARY KEY,
    tax_code VARCHAR(30) UNIQUE NOT NULL,
    tax_name VARCHAR(100) NOT NULL,
    rate_percent DECIMAL(7,3) NOT NULL,
    effective_from DATE NOT NULL,
    effective_until DATE,
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS service_settlements (
    settlement_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    service_type VARCHAR(50) NOT NULL,
    service_reference_id VARCHAR(100) NOT NULL,
    provider_type VARCHAR(60),
    provider_id VARCHAR(100),
    gross_amount DECIMAL(14,2) NOT NULL,
    commission_amount DECIMAL(14,2) DEFAULT 0,
    tax_amount DECIMAL(14,2) DEFAULT 0,
    net_amount DECIMAL(14,2) NOT NULL,
    settlement_status ENUM('PENDING','READY','SETTLED','FAILED') DEFAULT 'PENDING',
    settlement_date DATETIME,
    UNIQUE(service_type,service_reference_id)
);

-- ============================================================================
-- 49. OPERATIONS / INCIDENTS / DISRUPTION MANAGEMENT
-- ============================================================================

CREATE TABLE IF NOT EXISTS operational_incidents (
    incident_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    train_id INT,
    station_id INT,
    journey_date DATE,
    incident_type ENUM('DELAY','BREAKDOWN','ACCIDENT','SECURITY','WEATHER','STAFF','TRACK','SIGNAL','OTHER') NOT NULL,
    severity ENUM('LOW','MEDIUM','HIGH','CRITICAL') DEFAULT 'MEDIUM',
    title VARCHAR(200) NOT NULL,
    description VARCHAR(2000),
    started_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME,
    status ENUM('OPEN','MITIGATED','RESOLVED','CLOSED') DEFAULT 'OPEN',
    FOREIGN KEY(train_id) REFERENCES trains(train_id) ON DELETE SET NULL,
    FOREIGN KEY(station_id) REFERENCES stations(station_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS passenger_reaccommodation (
    reaccommodation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pnr BIGINT NOT NULL,
    old_train_id INT,
    new_train_id INT,
    old_journey_date DATE,
    new_journey_date DATE,
    reason VARCHAR(500) NOT NULL,
    status ENUM('OFFERED','ACCEPTED','DECLINED','COMPLETED','CANCELLED') DEFAULT 'OFFERED',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(pnr) REFERENCES bookings(pnr) ON DELETE CASCADE,
    FOREIGN KEY(old_train_id) REFERENCES trains(train_id),
    FOREIGN KEY(new_train_id) REFERENCES trains(train_id)
);

-- ============================================================================
-- 50. ADMIN / CONFIGURATION / FEATURE FLAGS
-- ============================================================================

CREATE TABLE IF NOT EXISTS feature_flags (
    feature_flag_id INT AUTO_INCREMENT PRIMARY KEY,
    flag_key VARCHAR(100) UNIQUE NOT NULL,
    description VARCHAR(500),
    enabled BOOLEAN DEFAULT FALSE,
    rollout_percent DECIMAL(5,2) DEFAULT 100,
    environment ENUM('DEV','STAGING','PRODUCTION','ALL') DEFAULT 'ALL',
    updated_by BIGINT,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY(updated_by) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS admin_action_requests (
    admin_action_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    staff_id BIGINT NOT NULL,
    action_code VARCHAR(100) NOT NULL,
    target_type VARCHAR(100),
    target_id VARCHAR(100),
    reason VARCHAR(1000) NOT NULL,
    approval_required BOOLEAN DEFAULT FALSE,
    approved_by BIGINT,
    status ENUM('REQUESTED','APPROVED','REJECTED','EXECUTED','CANCELLED') DEFAULT 'REQUESTED',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    executed_at DATETIME,
    FOREIGN KEY(staff_id) REFERENCES staff_users(staff_id),
    FOREIGN KEY(approved_by) REFERENCES staff_users(staff_id) ON DELETE SET NULL
);

-- ============================================================================
-- 51. ADDITIONAL INDEXES
-- ============================================================================

CREATE INDEX idx_users_status ON users(account_status);
CREATE INDEX idx_trains_status ON trains(service_status);
CREATE INDEX idx_journey_date_status ON train_journey_instances(journey_date,operating_status);
CREATE INDEX idx_journey_seat_status ON journey_seat_inventory(journey_instance_id,inventory_status);
CREATE INDEX idx_bus_booking_user_date ON bus_bookings(user_id,journey_date);
CREATE INDEX idx_flight_booking_user ON flight_bookings(user_id,status);
CREATE INDEX idx_hotel_inventory_date ON hotel_room_inventory(inventory_date);
CREATE INDEX idx_retiring_booking_date ON retiring_room_bookings(check_in,check_out,status);
CREATE INDEX idx_lounge_booking_time ON lounge_bookings(start_time,end_time,status);
CREATE INDEX idx_catering_tracking_order ON catering_delivery_tracking(catering_order_id,event_time);
CREATE INDEX idx_ledger_date ON ledger_entries(entry_date);
CREATE INDEX idx_incident_status ON operational_incidents(status,started_at);
CREATE INDEX idx_documents_pnr ON travel_documents(pnr,document_type);
CREATE INDEX idx_qr_status ON qr_tokens(status,expires_at);

-- ============================================================================
-- 52. PRODUCTION VIEWS
-- ============================================================================

DROP VIEW IF EXISTS vw_production_booking_dashboard;
CREATE VIEW vw_production_booking_dashboard AS
SELECT
    b.pnr,
    u.username,
    u.full_name AS customer_name,
    t.train_number,
    t.train_name,
    src.station_code AS source_code,
    dst.station_code AS destination_code,
    b.journey_date,
    c.class_code,
    q.quota_code,
    b.total_passengers,
    b.total_fare,
    b.booking_status,
    b.chart_prepared,
    b.is_tatkal,
    b.is_premium_tatkal,
    b.booking_channel,
    b.booking_date
FROM bookings b
JOIN users u ON u.user_id=b.user_id
JOIN trains t ON t.train_id=b.train_id
JOIN stations src ON src.station_id=b.source_station_id
JOIN stations dst ON dst.station_id=b.destination_station_id
JOIN classes c ON c.class_id=b.class_id
JOIN quota_types q ON q.quota_id=b.quota_id;

DROP VIEW IF EXISTS vw_live_train_status;
CREATE VIEW vw_live_train_status AS
SELECT
    l.live_run_id,
    l.train_id,
    t.train_number,
    t.train_name,
    l.journey_date,
    cs.station_code AS current_station_code,
    ns.station_code AS next_station_code,
    l.status,
    l.delay_minutes,
    l.last_updated
FROM live_train_runs l
JOIN trains t ON t.train_id=l.train_id
LEFT JOIN stations cs ON cs.station_id=l.current_station_id
LEFT JOIN stations ns ON ns.station_id=l.next_station_id;

DROP VIEW IF EXISTS vw_finance_daily;
CREATE VIEW vw_finance_daily AS
SELECT
    DATE(entry_date) ledger_date,
    SUM(debit) total_debit,
    SUM(credit) total_credit,
    SUM(credit-debit) net_amount
FROM ledger_entries
GROUP BY DATE(entry_date);

DROP VIEW IF EXISTS vw_service_catalog;
CREATE VIEW vw_service_catalog AS
SELECT 'TRAIN_TICKETING' AS service_code,'Train E-Ticketing' AS service_name,TRUE AS is_enabled
UNION ALL SELECT 'BUS_BOOKING','IRCTC Bus',TRUE
UNION ALL SELECT 'FLIGHT_BOOKING','IRCTC Air / Flights',TRUE
UNION ALL SELECT 'HOTELS','Hotels',TRUE
UNION ALL SELECT 'TOURS','Tour Packages / Tourism',TRUE
UNION ALL SELECT 'E_CATERING','E-Catering',TRUE
UNION ALL SELECT 'RETIRING_ROOM','Retiring Rooms',TRUE
UNION ALL SELECT 'LOUNGE','Railway Lounges',TRUE
UNION ALL SELECT 'FERRY','Ferry / Water Transport',TRUE
UNION ALL SELECT 'PARCEL','Parcel / Logistics',TRUE
UNION ALL SELECT 'CAB','Station Cab / Transfer',TRUE
UNION ALL SELECT 'INSURANCE','Travel Insurance',TRUE
UNION ALL SELECT 'SUPPORT','Customer Support',TRUE;

-- ============================================================================
-- 53. PRODUCTION PROCEDURES
-- ============================================================================

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_release_expired_holds$$
CREATE PROCEDURE sp_release_expired_holds()
BEGIN
    UPDATE booking_holds
    SET status='EXPIRED'
    WHERE status='ACTIVE' AND expires_at < NOW();

    UPDATE journey_seat_inventory
    SET inventory_status='AVAILABLE',
        held_until=NULL,
        booking_passenger_id=NULL
    WHERE inventory_status='HELD'
      AND held_until IS NOT NULL
      AND held_until < NOW();
END$$

DROP PROCEDURE IF EXISTS sp_create_booking_hold$$
CREATE PROCEDURE sp_create_booking_hold(
    IN p_user_id BIGINT,
    IN p_train_id INT,
    IN p_class_id INT,
    IN p_quota_id INT,
    IN p_journey_date DATE,
    IN p_passenger_count INT,
    IN p_amount DECIMAL(12,2),
    IN p_hold_minutes INT
)
BEGIN
    DECLARE v_token VARCHAR(120);
    SET v_token=CONCAT('HLD-',UUID());

    INSERT INTO booking_holds(
        hold_token,user_id,train_id,class_id,journey_date,quota_id,
        passenger_count,amount,expires_at
    )
    VALUES(
        v_token,p_user_id,p_train_id,p_class_id,p_journey_date,p_quota_id,
        p_passenger_count,p_amount,DATE_ADD(NOW(),INTERVAL p_hold_minutes MINUTE)
    );

    SELECT LAST_INSERT_ID() AS hold_id,v_token AS hold_token;
END$$

DROP PROCEDURE IF EXISTS sp_record_wallet_transaction$$
CREATE PROCEDURE sp_record_wallet_transaction(
    IN p_user_id BIGINT,
    IN p_type VARCHAR(20),
    IN p_amount DECIMAL(12,2),
    IN p_reference_type VARCHAR(50),
    IN p_reference_id VARCHAR(100)
)
BEGIN
    DECLARE v_wallet_id BIGINT;
    DECLARE v_balance DECIMAL(14,2);

    SELECT wallet_id,balance INTO v_wallet_id,v_balance
    FROM wallets WHERE user_id=p_user_id FOR UPDATE;

    IF v_wallet_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Wallet not found';
    END IF;

    IF p_type='DEBIT' AND v_balance < p_amount THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Insufficient wallet balance';
    END IF;

    IF p_type IN('CREDIT','REFUND','REVERSAL') THEN
        SET v_balance=v_balance+p_amount;
    ELSEIF p_type='DEBIT' THEN
        SET v_balance=v_balance-p_amount;
    ELSE
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid wallet transaction type';
    END IF;

    UPDATE wallets SET balance=v_balance WHERE wallet_id=v_wallet_id;

    INSERT INTO wallet_transactions(
        wallet_id,transaction_type,amount,reference_type,reference_id,balance_after
    )
    VALUES(v_wallet_id,p_type,p_amount,p_reference_type,p_reference_id,v_balance);

    SELECT v_balance AS wallet_balance;
END$$

DROP PROCEDURE IF EXISTS sp_award_loyalty_points$$
CREATE PROCEDURE sp_award_loyalty_points(
    IN p_user_id BIGINT,
    IN p_points BIGINT,
    IN p_reference_type VARCHAR(60),
    IN p_reference_id VARCHAR(100),
    IN p_description VARCHAR(500)
)
BEGIN
    DECLARE v_account BIGINT;
    DECLARE v_balance BIGINT;

    SELECT loyalty_account_id,points_balance
    INTO v_account,v_balance
    FROM loyalty_accounts
    WHERE user_id=p_user_id
    FOR UPDATE;

    IF v_account IS NULL THEN
        INSERT INTO loyalty_accounts(user_id,points_balance,lifetime_points)
        VALUES(p_user_id,p_points,p_points);
        SET v_account=LAST_INSERT_ID();
        SET v_balance=p_points;
    ELSE
        SET v_balance=v_balance+p_points;
        UPDATE loyalty_accounts
        SET points_balance=v_balance,lifetime_points=lifetime_points+p_points
        WHERE loyalty_account_id=v_account;
    END IF;

    INSERT INTO loyalty_transactions(
        loyalty_account_id,transaction_type,points,reference_type,reference_id,
        description,balance_after
    )
    VALUES(
        v_account,'EARN',p_points,p_reference_type,p_reference_id,
        p_description,v_balance
    );

    SELECT v_balance AS points_balance;
END$$

DROP PROCEDURE IF EXISTS sp_pnr_full_details$$
CREATE PROCEDURE sp_pnr_full_details(IN p_pnr BIGINT)
BEGIN
    SELECT * FROM vw_pnr_status WHERE pnr=p_pnr;
    SELECT * FROM vw_passenger_seat_status WHERE pnr=p_pnr;
    SELECT payment_id,amount,payment_mode,payment_status,completed_at
    FROM payments WHERE pnr=p_pnr ORDER BY payment_id;
    SELECT refund_id,refund_reference,refund_amount,refund_status,refund_method
    FROM refunds WHERE pnr=p_pnr ORDER BY refund_id;
    SELECT catering_order_id,order_status,total_amount,ordered_at
    FROM catering_orders WHERE pnr=p_pnr ORDER BY catering_order_id;
    SELECT insurance_id,status,premium_amount,coverage_amount
    FROM travel_insurance WHERE pnr=p_pnr ORDER BY insurance_id;
END$$

DROP PROCEDURE IF EXISTS sp_admin_train_health$$
CREATE PROCEDURE sp_admin_train_health(IN p_train_id INT, IN p_journey_date DATE)
BEGIN
    SELECT
        t.train_number,t.train_name,
        COUNT(DISTINCT tc.coach_id) AS coaches,
        COUNT(DISTINCT s.seat_id) AS configured_seats,
        COUNT(DISTINCT b.pnr) AS bookings,
        COALESCE(SUM(b.total_passengers),0) AS booked_passengers,
        COALESCE(SUM(CASE WHEN b.booking_status='WAITLISTED' THEN b.total_passengers ELSE 0 END),0) AS waitlisted_passengers,
        COALESCE(MAX(l.delay_minutes),0) AS latest_delay_minutes,
        COALESCE(MAX(l.status),'NOT_STARTED') AS live_status
    FROM trains t
    LEFT JOIN train_coaches tc ON tc.train_id=t.train_id AND tc.is_active=TRUE
    LEFT JOIN seats s ON s.coach_id=tc.coach_id AND s.is_active=TRUE
    LEFT JOIN bookings b ON b.train_id=t.train_id AND b.journey_date=p_journey_date
    LEFT JOIN live_train_runs l ON l.train_id=t.train_id AND l.journey_date=p_journey_date
    WHERE t.train_id=p_train_id
    GROUP BY t.train_id,t.train_number,t.train_name;
END$$

DELIMITER ;

-- ============================================================================
-- 54. SECURITY / BUSINESS RULE TRIGGERS
-- ============================================================================

DELIMITER $$

DROP TRIGGER IF EXISTS trg_wallet_no_negative$$
CREATE TRIGGER trg_wallet_no_negative
BEFORE UPDATE ON wallets
FOR EACH ROW
BEGIN
    IF NEW.balance < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Wallet balance cannot be negative';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_payment_amount_positive$$
CREATE TRIGGER trg_payment_amount_positive
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    IF NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Payment amount must be greater than zero';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_refund_not_above_payment$$
CREATE TRIGGER trg_refund_not_above_payment
BEFORE INSERT ON refunds
FOR EACH ROW
BEGIN
    DECLARE v_paid DECIMAL(12,2) DEFAULT 0;
    SELECT COALESCE(SUM(amount),0) INTO v_paid
    FROM payments
    WHERE pnr=NEW.pnr AND payment_status IN('SUCCESS','REFUNDED','PARTIALLY_REFUNDED');

    IF NEW.refund_amount > v_paid THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Refund exceeds paid amount';
    END IF;
END$$

DELIMITER ;

-- ============================================================================
-- 55. PRODUCTION SEED DATA
-- ============================================================================

INSERT IGNORE INTO roles(role_code,role_name,description,is_system_role,is_active) VALUES
('SUPER_ADMIN','Super Administrator','Full platform administration',TRUE,TRUE),
('OPERATIONS_ADMIN','Operations Administrator','Train and station operations',TRUE,TRUE),
('FINANCE_ADMIN','Finance Administrator','Payments, refunds and reconciliation',TRUE,TRUE),
('SUPPORT_ADMIN','Support Administrator','Customer support and complaints',TRUE,TRUE),
('CATERING_ADMIN','Catering Administrator','E-catering management',TRUE,TRUE),
('TOURISM_ADMIN','Tourism Administrator','Hotels, tours and travel services',TRUE,TRUE),
('SECURITY_AUDITOR','Security Auditor','Audit and security monitoring',TRUE,TRUE);

INSERT IGNORE INTO permissions(permission_code,permission_name,module_name,description) VALUES
('TRAIN_SEARCH','Search trains','TRAIN','Search train services'),
('TRAIN_BOOK','Book train','TRAIN','Create train bookings'),
('TRAIN_CANCEL','Cancel train booking','TRAIN','Cancel train booking'),
('PNR_VIEW','View PNR','TRAIN','View PNR status'),
('TRAIN_OPERATIONS','Manage train operations','OPERATIONS','Live train and disruption operations'),
('PAYMENT_VIEW','View payments','FINANCE','Payment visibility'),
('REFUND_PROCESS','Process refunds','FINANCE','Refund processing'),
('USER_MANAGE','Manage users','SECURITY','Customer account administration'),
('STAFF_MANAGE','Manage staff','SECURITY','Staff and role administration'),
('AUDIT_VIEW','View audit logs','SECURITY','Security and audit access'),
('CATERING_MANAGE','Manage catering','CATERING','Vendors, menu and orders'),
('HOTEL_MANAGE','Manage hotels','TOURISM','Hotel inventory'),
('TOUR_MANAGE','Manage tours','TOURISM','Tour packages'),
('BUS_MANAGE','Manage buses','BUS','Bus services'),
('FLIGHT_MANAGE','Manage flights','AIR','Flight inventory'),
('SUPPORT_MANAGE','Manage support','SUPPORT','Tickets and escalation');

INSERT IGNORE INTO station_amenities(amenity_code,amenity_name,description) VALUES
('WIFI','Wi-Fi','Station Wi-Fi'),
('WAITING_ROOM','Waiting Room','Passenger waiting facility'),
('FOOD_COURT','Food Court','Food and beverage facilities'),
('TOILET','Toilets','Passenger toilets'),
('DRINKING_WATER','Drinking Water','Safe drinking water'),
('ESCALATOR','Escalator','Passenger escalator'),
('LIFT','Lift','Passenger lift'),
('WHEELCHAIR','Wheelchair Assistance','Accessibility support'),
('CLOAK_ROOM','Cloak Room','Luggage storage'),
('PARKING','Parking','Vehicle parking');

INSERT IGNORE INTO feature_flags(flag_key,description,enabled,rollout_percent,environment) VALUES
('TRAIN_BOOKING','Online train booking',TRUE,100,'PRODUCTION'),
('TATKAL','Tatkal booking engine',TRUE,100,'PRODUCTION'),
('PREMIUM_TATKAL','Premium Tatkal engine',TRUE,100,'PRODUCTION'),
('ECATERING','E-catering',TRUE,100,'PRODUCTION'),
('BUS_BOOKING','Bus ticketing',TRUE,100,'PRODUCTION'),
('FLIGHT_BOOKING','Flight ticketing',TRUE,100,'PRODUCTION'),
('HOTEL_BOOKING','Hotel booking',TRUE,100,'PRODUCTION'),
('TOURISM','Tour packages and tourism',TRUE,100,'PRODUCTION'),
('LOUNGE','Lounge booking',TRUE,100,'PRODUCTION'),
('RETIRING_ROOM','Retiring room booking',TRUE,100,'PRODUCTION'),
('FERRY','Ferry booking',TRUE,100,'PRODUCTION'),
('PARCEL','Parcel services',TRUE,100,'PRODUCTION'),
('LOYALTY','Loyalty and rewards',TRUE,100,'PRODUCTION'),
('QR_TICKET','QR / digital document verification',TRUE,100,'PRODUCTION');

INSERT IGNORE INTO tax_rates(tax_code,tax_name,rate_percent,effective_from,is_active)
VALUES('GST','Goods and Services Tax',5,'2026-01-01',TRUE);

INSERT IGNORE INTO ledger_accounts(account_code,account_name,account_type) VALUES
('CASH','Cash / Bank', 'ASSET'),
('CUSTOMER_WALLET','Customer Wallet Liability','LIABILITY'),
('TRAIN_FARE_REVENUE','Train Fare Revenue','REVENUE'),
('SERVICE_FEE_REVENUE','Service / Convenience Fee Revenue','REVENUE'),
('REFUND_PAYABLE','Refund Payable','LIABILITY'),
('CATERING_REVENUE','Catering Revenue','REVENUE'),
('HOTEL_COMMISSION','Hotel Commission Revenue','REVENUE'),
('TOUR_REVENUE','Tourism Revenue','REVENUE'),
('BUS_COMMISSION','Bus Commission Revenue','REVENUE'),
('FLIGHT_COMMISSION','Flight Commission Revenue','REVENUE');

-- ============================================================================
-- 56. FINAL PRODUCTION REPORT
-- ============================================================================

SELECT 'PRODUCTION SCHEMA READY' AS status;
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema=DATABASE();

SELECT
    (SELECT COUNT(*) FROM users) AS users,
    (SELECT COUNT(*) FROM stations) AS stations,
    (SELECT COUNT(*) FROM trains) AS trains,
    (SELECT COUNT(*) FROM bookings) AS bookings,
    (SELECT COUNT(*) FROM booking_passengers) AS passengers,
    (SELECT COUNT(*) FROM payments) AS payments,
    (SELECT COUNT(*) FROM refunds) AS refunds,
    (SELECT COUNT(*) FROM catering_orders) AS catering_orders,
    (SELECT COUNT(*) FROM hotel_bookings) AS hotel_bookings,
    (SELECT COUNT(*) FROM tour_bookings) AS tour_bookings,
    (SELECT COUNT(*) FROM parcel_bookings) AS parcel_bookings,
    (SELECT COUNT(*) FROM bus_bookings) AS bus_bookings,
    (SELECT COUNT(*) FROM flight_bookings) AS flight_bookings,
    (SELECT COUNT(*) FROM ferry_bookings) AS ferry_bookings,
    (SELECT COUNT(*) FROM support_tickets) AS support_tickets;

SET FOREIGN_KEY_CHECKS=1;

-- ============================================================================
-- END OF IRCTC MEGA COMPLETE v5 PRODUCTION EXTENSION
-- ============================================================================
