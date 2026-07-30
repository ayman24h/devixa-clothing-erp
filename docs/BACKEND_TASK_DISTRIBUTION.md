# Backend Task Distribution
## Project: Devixa ERP Backend (.NET 9 + PostgreSQL / SQL Server)

**Project Start Date**: 18 July 2026  
**Project End Date**: 12 August 2026  
**Total Duration**: 25 Working Days (5 Weeks)

---

## 👨‍💻 Developer 1: Eng Mayar
### Responsibility: Core System, Security & Administration

---

### 🚀 Sprint 0 (18 Jul 2026 – 20 Jul 2026)
#### Project Initialization
* Create ASP.NET Core Web API project (.NET 9)
* Implement Clean Architecture (`Domain`, `Application`, `Infrastructure`, `Api`)
* Configure PostgreSQL / SQL Server Database Connection
* Configure Entity Framework Core 9 (EF Core 9) & Migrations
* Configure Docker & Docker Compose (`docker-compose.yml`)
* Configure Swagger / OpenAPI Documentation
* Configure Serilog & Structured Logging
* Configure Global Exception Handling Middleware
* Configure Environment Variables (`appsettings.json`, `.env`)
* Configure Dependency Injection & AutoMapper / Mapster
* Configure API Versioning (`/api/v1/`)

#### Deliverables
* Standardized Project Structure
* Running Docker Environment
* Connected PostgreSQL / SQL Server Database
* Interactive Swagger API UI
* Initial CI/CD Ready Repository Setup

**Deadline**: 20 July 2026

---

### 🔐 Sprint 1 (21 Jul 2026 – 24 Jul 2026)
#### Authentication & Identity
* JWT Authentication System (Access Tokens & Refresh Tokens)
* Login, Logout, and Token Renewal APIs
* Claims-Based Authorization & Custom Policies
* Password Hashing (BCrypt / Argon2 / ASP.NET Identity)
* Token Validation Middleware & Blacklisting

#### User Management (Users)
* Full CRUD Operations for Users
* Search, Multi-Column Filtering, Sorting, and Pagination
* Soft Delete Implementation (`IsDeleted`, `DeletedAt`)
* User Branch Assignment

#### Roles & Permissions (RBAC)
* Full CRUD Operations for Roles
* Full CRUD Operations for Permissions (Module-based permissions)
* Assign / Revoke Permissions to Roles
* Role-Based Access Control (RBAC) Enforcement on Endpoints

#### Deliverables
* Fully functional authentication & authorization system
* Complete User Management API
* Role & Permission Management API

**Deadline**: 24 July 2026

---

### 🏢 Sprint 2 (25 Jul 2026 – 30 Jul 2026)
#### Company & Multi-Tenant Management
* Company Profile CRUD (Logo, Tax Number, Contact Info, Print Headers)
* Company System Settings & Global Configurations

#### Branches Management
* Branch CRUD Operations
* Multi-Branch Support & Branch Data Isolation
* Branch Manager & User Linking

#### Customer CRM Management
* Customer CRUD Operations & Contact Info
* Customer Account Balance Tracking (Debt Ledger)
* Customer Purchase History API
* Customer Installment Contract History API

#### Supplier Management
* Supplier CRUD Operations & Contact Info
* Supplier Balance & Purchases History

#### Deliverables
* Company & Settings Management APIs
* Branch Management APIs
* Customer CRM & Ledger Management APIs
* Supplier Management APIs

**Deadline**: 30 July 2026

---

### 📊 Sprint 3 (31 Jul 2026 – 04 Aug 2026)
#### Reports & Dashboards
* Executive Dashboard APIs (Today's Sales, Cash Flow, Overdue Installments, Active Customers)
* Sales Reports APIs (Daily, Monthly, By Branch, By Employee)
* Customer Debt & Statement Reports APIs
* Outstanding Debts & Overdue Installments Report APIs

#### Audit Trail & System Monitoring
* Audit Logging Middleware (Intercepting EF Core SaveChanges)
* User Activity Logs API (Track WHO changed WHAT and WHEN)
* System Logs & Error Performance Logs

#### Error Handling & Validation
* Global Exception Handling & Uniform Error Responses
* Request Body Validation using FluentValidation

#### Deliverables
* Dashboard Aggregation APIs
* Reporting & Financial Summary APIs
* Audit Logging & Activity Trail Module

**Deadline**: 04 August 2026

---

### 💾 Sprint 4 (05 Aug 2026 – 07 Aug 2026)
#### Backup & Infrastructure System
* Automated Database Backup Script / API
* Database Restore Mechanism
* Scheduled Background Backups (Hangfire Job)

#### Documentation & Testing
* Complete Swagger Annotations & DTO Examples
* Unit Tests for Core Security & User Services
* Integration Tests for Auth & Administration Endpoints

#### Deliverables
* Database Backup & Recovery Module
* Comprehensive Swagger API Documentation
* Unit & Integration Test Coverage Report

**Deadline**: 07 August 2026

---

## 👩‍💻 Developer 2: Eng Yara
### Responsibility: ERP Business Logic, Inventory, Sales & Installments

---

### 📦 Sprint 1 (21 Jul 2026 – 24 Jul 2026)
#### Master Data Catalog
* Categories CRUD Operations
* Brands CRUD Operations
* Products CRUD Operations (Purchase Price, Cash Price, Installment Price, Min Stock, Warranty Months)
* Barcode & Code Management (Code 128 / EAN generation)
* SKU & Product Code Search APIs

#### Unique Serial Numbers Management (IMEI / S/N Engine)
* CRUD Operations for Product Serials
* Custom Serial Prefix Engine Integration (`SN-`, `IMEI-`, Zero Padding)
* Serial Lifecycle Status Management (`Available`, `Reserved`, `Sold`, `Returned`, `Damaged`, `Lost`)
* Serial Lookup & Full History Tracking API (Vendor -> Invoice -> Customer)

#### Deliverables
* Complete Product Catalog API
* Unique Product Serial Tracking & Lifecycle Module

**Deadline**: 24 July 2026

---

### 🏭 Sprint 2 (25 Jul 2026 – 30 Jul 2026)
#### Inventory Management
* Current Stock Calculation (Real-time Stock Levels per Branch)
* Quantity Alert Management (Low Stock Alerts)

#### Stock Movements & Warehouse Transactions
* Purchase Ingestion (Adding Purchase Invoices & Bulk Serial Ingestion)
* Sale Movements & Auto Stock Decrements
* Return Movements & Auto Serial Re-entry
* Stock Adjustment (Damaged / Lost / Found Stock)
* Stock Movements History Log

#### Stock Transfers (Multi-Warehouse)
* Branch-to-Branch Stock Transfer Request Workflow
* Transfer Approval & Serial Re-assignment to New Branch

#### Deliverables
* Real-time Inventory Management APIs
* Stock Movement Log Module
* Multi-Branch Stock Transfer Workflow

**Deadline**: 30 July 2026

---

### 🧾 Sprint 3 (31 Jul 2026 – 04 Aug 2026)
#### Invoices Engine (Sales & POS)
* Create Cash Invoice API (With Serial Selection & Auto Lock)
* Invoice Items & Pricing Calculation
* Discount Calculation (Percentage / Fixed Value)
* Subtotal, Total, Paid, and Remaining Debt Calculation
* Invoice Status Management (`Active`, `Cancelled`, `Returned`)
* Invoice Cancellation & Stock Reversal Workflow

#### Payments & Treasury Processing
* Payment Entry APIs (Cash, Bank Transfer, Safe)
* Payment Validation & Customer Account Balance Update

#### Deliverables
* Cash Sales & Invoicing Module
* Payment Processing & Treasury API

**Deadline**: 04 August 2026

---

### 💳 Sprint 4 (05 Aug 2026 – 07 Aug 2026)
#### Installment System (Amortization Engine)
* Installment Contract Generation API (Down Payment, Profit Rate, Duration)
* Installment Due Date Schedule Generation
* Installment Payment Collection API (Full & Partial Payments)
* Remaining Contract Balance Calculation
* Payment Distribution Logic (Oldest Overdue Installment First)
* Customer Debt Ledger Live Updates

#### Financial & Profit Logic
* Net Profit Calculation (Cash Profit vs Installment Profit - Cost of Goods Sold)
* Inventory Valuation Reports (At Cost Price vs At Selling Price)
* Stock Movements & Turnover Reports

#### Deliverables
* Full Installment Contracts & Collection Module
* Financial Net Profit & Profit Margin Calculator
* Inventory & Stock Value Reporting

**Deadline**: 07 August 2026

---

## 🤝 Shared Tasks (Eng Mayar & Eng Yara)

---

### 🔍 Sprint 0 (18 Jul 2026 – 20 Jul 2026)
#### Project Analysis & Schema Mapping
* Review Flutter Desktop Project Code & Business Logic
* Review Drift SQLite Database Structure (45+ Tables)
* Extract All Database Schema Models & Relationships
* Map SQLite Schema to PostgreSQL / SQL Server EF Core Entities
* Design Complete Entity Relationship Diagram (ERD)
* Review ERP Business Rules & Edge Cases
* Define Uniform API Contracts (DTOs, Request & Response Interfaces)
* Review Offline-First Application Workflows & Hybrid Sync Protocol

#### Deliverables
* Complete ERD Diagram Document
* Database Mapping Specification Document
* Standardized API Contracts Document
* Business Logic & Rule Book Document

**Deadline**: 20 July 2026

---

### 🔗 Sprint 5 – Integration (08 Aug 2026 – 10 Aug 2026)
#### System Integration & End-to-End Testing
* Integrate Core Administration with ERP Business Logic Modules
* Verify Foreign Keys & EF Core Cascade/Restrict Relationships
* Review all REST API Endpoints & Status Codes
* Review DTO Validation Rules & Swagger Examples
* Validate Authentication & Authorization Across All Modules
* Validate Complex Business Logic (Serial Locking, Installment Profit, Returns)
* API Integration Testing & Postman Collection Execution

#### Deliverables
* Fully Integrated .NET 9 Backend Solution
* Stable, Verified API Endpoints
* End-to-End Tested Business Workflows

**Deadline**: 10 August 2026

---

### 🚀 Sprint 5 – Final Testing & Deployment (11 Aug 2026 – 12 Aug 2026)
#### Final Quality Assurance & Release
* End-to-End User Scenario Testing
* Bug Fixing & Code Refactoring
* Database Indexing & Performance Optimization
* Security & Vulnerability Review (OWASP API Top 10)
* Docker & Docker Compose Production Validation
* Production Server Deployment Testing
* Final Database Migration Validation & Seeding

#### Deliverables
* Production-Ready .NET 9 Backend System
* Release Candidate Candidate (RC) Package
* Docker Deployment & Hosting Package

**Deadline**: 12 August 2026

---

## 📅 Project Timeline

| Phase | Duration | Start Date | End Date |
|---|---|---|---|
| **Project Analysis & Architecture Setup** | 3 Days | 18 Jul 2026 | 20 Jul 2026 |
| **Sprint 1** | 4 Days | 21 Jul 2026 | 24 Jul 2026 |
| **Sprint 2** | 6 Days | 25 Jul 2026 | 30 Jul 2026 |
| **Sprint 3** | 5 Days | 31 Jul 2026 | 04 Aug 2026 |
| **Sprint 4** | 3 Days | 05 Aug 2026 | 07 Aug 2026 |
| **Integration** | 3 Days | 08 Aug 2026 | 10 Aug 2026 |
| **Final Testing & Deployment** | 2 Days | 11 Aug 2026 | 12 Aug 2026 |

---

## 🏁 Final Deadline
* **Project Start**: 18 July 2026  
* **Project Delivery**: 12 August 2026  
* **Total Duration**: 25 Working Days (5 Weeks)

---

## 📋 Responsibility Summary

### 👩‍💻 Eng Mayar
**Core System & Administration**:
* Project Initialization & Clean Architecture
* Dependency Injection & API Versioning
* Docker & Docker Compose Infrastructure
* PostgreSQL / EF Core Setup
* JWT Authentication & Refresh Tokens
* Password Hashing & Security Policies
* Role-Based Access Control (RBAC)
* Users, Roles, and Permissions APIs
* Company & Multi-Branch Management
* Customers CRM & Suppliers Management
* Executive Dashboard & Reporting APIs
* Audit Logging, System Activity Logs & Error Handling
* Database Backup & Restore Infrastructure
* Swagger Documentation & Unit/Integration Tests

### 👩‍💻 Eng Yara
**ERP Business Logic & Inventory Operations**:
* Categories, Brands, Products Master Data
* Unique Serial Numbers (IMEI / S/N) Engine & Lifecycle Management
* Stock Levels, Low Stock Alerts, and Inventory Management
* Stock Movements (Purchase, Sale, Return, Adjustment)
* Multi-Branch Stock Transfers Workflow
* Invoices Engine (Cash Invoices, Pricing, Discounts)
* Payments Processing & Treasury Validation
* Installment Contracts, Amortization Engine & Due Date Schedules
* Installment Collection & Payment Distribution Logic
* Customer Debt Ledger Live Updates
* Net Profit Calculation & Inventory Valuation Reports
* ERP Business Rules & Business Validation Workflows
