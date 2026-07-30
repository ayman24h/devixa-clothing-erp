# 🏢 Devixa ERP System — نظام إدارة متكامل لمحلات الإلكترونيات وأنظمة التقسيط

[![Flutter](https://img.shields.io/badge/Flutter-3.29%2B-02569B?style=for-the-badge&logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.9%2B-0175C2?style=for-the-badge&logo=dart)](https://dart.dev)
[![.NET](https://img.shields.io/badge/.NET-9.0-512BD4?style=for-the-badge&logo=dotnet)](https://dotnet.microsoft.com)
[![SQLite](https://img.shields.io/badge/SQLite-Drift-003B57?style=for-the-badge&logo=sqlite)](https://drift.simonbinder.eu)
[![SQL Server](https://img.shields.io/badge/SQL_Server-2022-CC292B?style=for-the-badge&logo=microsoftsqlserver)](https://www.microsoft.com/sql-server)
[![Redis](https://img.shields.io/badge/Redis-Distributed_Lock-DC382D?style=for-the-badge&logo=redis)](https://redis.io)
[![License](https://img.shields.io/badge/License-Proprietary-red?style=for-the-badge)](#)

> **نظام إدارة مؤسسي متكامل (Enterprise Hybrid Cloud/Offline-First ERP)** مُصمم خصيصاً لإدارة محلات الإلكترونيات، الهواتف، الأجهزة الكهربائية، وأنظمة البيع بالتقسيط والمبيعات النقدية، مع تتبع دقيق لأرقام السيريال/IMEI ومحرك طباعة بصري متقدم ومزامنة سحابية هجينة.

---

## 📋 جدول المحتويات (Table of Contents)

1. [🚀 نظرة عامة ورؤية المشروع](#-نظرة-عامة-ورؤية-المشروع)
2. [✨ مميزات وإمكانيات النظام الشاملة](#-مميزات-وإمكانيات-النظام-الشاملة)
3. [🛠 التقنيات المستخدمة (Tech Stack)](#-التقنيات-المستخدمة-tech-stack)
4. [🏗 الهيكلية المعمارية (Architecture)](#-الهيكلية-المعمارية-architecture)
5. [🗄 قاعدة البيانات والمخطط (Database Schema)](#-قاعدة-البيانات-والمخطط-database-schema)
6. [💾 نظام النسخ الاحتياطي ومسارات البيانات (Backup & Data Paths)](#-نظام-النسخ-الاحتياطي-ومسارات-البيانات-backup--data-paths)
7. [🖨 نظام الطباعة والمصمم البصري (Enterprise Printing Subsystem)](#-نظام-الطباعة-والمصمم-البصري-enterprise-printing-subsystem)
8. [🌐 الباك إند والمزامنة السحابية (.NET 9 Backend & Sync)](#-الباك-إند-والمزامنة-السحابية-net-9-backend--sync)
9. [🗺 مسارات واجهة المستخدم (Frontend App Routes)](#-مسارات-واجهة-المستخدم-frontend-app-routes)
10. [⚙️ دليل التنصيب والتشغيل (Setup & Run Guide)](#️-دليل-التنصيب-والتشغيل-setup--run-guide)
11. [📂 هيكلية المجلدات بالمشروع (Project Structure)](#-هيكلية-المجلدات-بالمشروع-project-structure)

---

## 🚀 نظرة عامة ورؤية المشروع

تطوير **Devixa ERP System** جاء لحل المعضلات المعقدة في أنظمة بيع الإلكترونيات والأجهزة بالتقسيط:
- **دعم العمل أوفلاين كلياً (Offline-First)** مع المزامنة التلقائية فور توفر الإنترنت.
- **تتبع دورة حياة السيريال/IMEI** من لحظة توريده من المورد، مروراً بتخزينه في المحل، وحتى بيعه نقداً أو بالتقسيط وضمانه والمرتجع.
- **خوارزميات حساب الأقساط والأرباح (Installment Amortization Engine)** بدقة متناهية ومعالجة المدفوعات الجزئية والأقساط المتأخرة.
- **محرك طباعة حراري ومستندات هجين (Dynamic Printing & Thermal Receipts)** يدعم التصميم البصري والسحب والإفلات.
- **أمان عالي المستوى (Enterprise Security & Audit Trail)** وصلاحيات قائمة على الأدوار (RBAC).

---

## ✨ مميزات وإمكانيات النظام الشاملة

### 1. 🛒 نقطة البيع والمبيعات (Sales & POS Engine)
* إنشاء فواتير مبيعات **نقدية (Cash)** أو **تقسيط (Installment)** بواجهة سريعة وسلسة.
* قراءة واختيار أرقام السيريال/IMEI عبر **بار كود أو ماسح ضوئي**.
* تطبيق الخصومات على مستوى الفاتورة أو المنتج.
* التحقق اللحظي من توفر السيريال وعدم تكرار بيعه عبر قفل متزامن.
* طباعة الفاتورة تلقائياً بعد الحفظ مع إمكانية التعيين الافتراضي للطابعة.

### 2. 🗓 نظام محرك التقسيط والتحصيل (Installment Engine)
* حساب **الدفعة المقدمة (Down Payment)**، المتبقي، وفائدة التقسيط النسبية أو الثابتة.
* توليد جدول أقساط شهري تلقائي بدقة بالغة.
* تتبع حالات القسط: `pending` (معلق)، `paid` (مدفوع)، `late` (متأخر)، `cancelled` (ملغى).
* **إمكانية التحصيل الجزئي (Partial Payment)** أو الشامل للقسط وإصدار سند قبض فورياً.
* شاشة متخصصة لإدارة ومتابعة **الأقساط المتأخرة (Overdue Installments)** والعملاء المتعثرين.

### 3. 📱 تتبع دورة حياة السيريالات (Serial / IMEI Lifecycle Engine)
* السيريال هو الكيان الأساسي لجميع المنتجات ذات الأرقام التسلسلية (مثل الهواتف واللاب توب).
* تتبع كامل للحالات: `Available`, `Reserved`, `Sold`, `Returned`, `Damaged`, `Lost`.
* ربط السيريال بفاتورة الشراء والمورد، وفاتورة البيع والعميل، وفترة الضمان الشهري.

### 4. 📦 إدارة المخزون والجرد (Inventory & Stock Control)
* شجرة تصنيفات المنتجات (Categories) والماركات (Brands).
* تحديد **الحد الأدنى للمخزون (Min Stock)** للتنبيه التلقائي قبل نفاذ الكمية.
* سجل حركة المخزون (`StockMovements`) والتعديلات وحركات الجرد الفعلي (`InventoryCounts`).

### 5. 🚚 المشتريات وفواتير الموردين (Purchases & Suppliers)
* تسجيل فواتير المشتريات وتوريد الكميات والسيريالات دفعة واحدة (Bulk Serial Import).
* إدارة بيانات الموردين وكشوف حسابات الموردين وتتبع المبالغ المستحقة لهم.

### 6. 🔄 إدارة المرتجعات (Returns Engine)
* مرجوع فواتير كاملة أو مرجوع منتجات وسيريالات محددة.
* نظام **موافقة الإدارة (Approval Flow)** وحساب أسباب الإرجاع.
* إرجاع السيريال تلقائياً للمخزن بحالة `Returned` وإعادة احتساب المالية.

### 7. 💰 الخزينة والمصروفات (Treasury & Expenses)
* تسجيل المصروفات اليومية والإدارية وتقسيمها حسب الفئات (`ExpenseCategories`).
* تتبع حركة النقدية اليومية والسنودات وحركات الصندوق.

### 8. 👥 إدارة العملاء والضامنين (CRM & Customer Ledger)
* ملف شامل لكل عميل يضم: الاسم، الرقم القومي، الهاتف، العنوان، والضامنين.
* **كشف حساب العميل التراكمي (Customer Statement)** يوضح الفواتير والأقساط والمدفوعات والمتبقي.

### 9. 🖨 محرك الطباعة والتصميم البصري (Printing & Designer Subsystem)
* دعم الطباعة الحرارية (Thermal Receipt 80mm) ومستندات (A4 / A5).
* **مصمم القوالب البصري (Visual Template Designer)** بتخطيط Drag & Drop.
* دعم متغيرات dynamic placeholders مثل `{{company.name}}` و `{{invoice.total}}`.
* إسناد القوالب للطابعات والمستندات (Print Assignments).
* دعم العلامات المائية المدمجة (PAID, DRAFT, COPY, CONFIDENTIAL) والـ QR Code/Barcode.

### 10. 📊 التقارير والتحليلات (Reports & Analytics)
* تقارير المبيعات والأرباح والمنتجات الأكثر مبيعاً.
* تقارير الأقساط المستحقة والمتأخرة وتوقعات التدفقات النقدية.
* تصدير التقارير بصيغة PDF و Excel.

---

## 🛠 التقنيات المستخدمة (Tech Stack)

### 🎨 الواجهة الأمامية (Frontend - Desktop App)
* **Framework**: Flutter 3.29+ / SDK `>=3.9.0 <4.0.0`
* **State Management**: Flutter Riverpod (`flutter_riverpod`, `riverpod_annotation`, `riverpod_generator`) + Provider.
* **Navigation**: `go_router` (إدارة المسارات مع Middleware لحماية الصفحات).
* **Dependency Injection**: `get_it`.
* **Local Database**: `drift` (ORM على SQLite) + `sqlite3_flutter_libs`.
* **PDF & Printing**: `pdf`, `printing` مع خط **Cairo** المدمج محلياً لدعم اللغة العربية وتوجيه RTL أوفلاين 100%.
* **Design & UI**: Material Design 3 مع مظهر Glassmorphism ونظام الألوان المتناسق Dark/Light.

### ⚙️ الباك إند السحابي (Cloud Backend API)
* **Framework**: .NET 9 (ASP.NET Core Web API).
* **Architecture**: Clean Architecture (Domain, Application, Infrastructure, API) مع CQRS (MediatR).
* **Database**: SQL Server 2022 / PostgreSQL مع Entity Framework Core 9.
* **Concurrency & Locking**: Redis (لتفادي البيع المتزامن لنفس رقم السيريال من كاشيرين مختلفين).
* **Background Jobs**: Hangfire (لتحديث الأقساط المتأخرة تلقائياً وإرسال التقارير).
* **Real-time Hubs**: SignalR Core (للتنبيهات الفورية بين المحلات والفرع الرئيسي).
* **Auth**: ASP.NET Core Identity مع JWT Access Token (15 دقيقة) و Refresh Token (7 أيام).

---

## 🏗 الهيكلية المعمارية (Architecture)

يعتمد التطبيق في الفرونت إند على معمارية **Clean Architecture (Layered Feature-First Structure)**:

```text
lib/
├── app/                  # إعدادات التطبيق الرئيسية، الـ Routes، الـ Theme، الـ Localization
├── core/                 # الثوابت، الخدمات العامة، الطباعة، التحقق، المساعدات (Utils)
│   ├── printing/         # محرك الطباعة المؤسسي ومصمم القوالب البصري
│   └── services/         # خدمة قاعدة البيانات، النسخ الاحتياطي، الترخيص، الباركود
├── database/             # جداول SQLite، الـ DAOs، وإدارات الهجرة (Drift DB)
│   ├── daos/             # 18 Data Access Objects لحزم الاستعلامات
│   └── tables/           # 45+ جدولاً مفصلاً ومفهرساً
├── features/             # الموديولات الوظيفية (Feature-First)
│   ├── authentication/   # تسجيل الدخول وتحديد الصلاحيات
│   ├── customers/        # إدارة العملاء وكشوف الحسابات
│   ├── dashboard/        # لوحة التحكم ومؤشرات الأداء
│   ├── expenses/         # الخزينة والمصروفات
│   ├── installments/     # محرك الأقساط والتحصيل
│   ├── inventory/        # إدارة المخزون والجرد
│   ├── invoices/         # فواتير المبيعات وتفاصيلها
│   ├── products/         # المنتجات والتسعير
│   ├── purchases/        # فواتير الشراء والتوريد
│   ├── reports/          # التقارير والرسوم البيانية
│   ├── returns/          # المرتجعات ودورة الموافقة
│   ├── sales/            # شاشة كاشير نقطة البيع (POS)
│   ├── serials/          # تتبع أرقام السيريال/IMEI
│   ├── settings/         # الإعدادات العامة وإسناد الطابعات
│   └── users/            # إدارات المستخدمين والأدوار
└── shared/               # العناصر والواجهات المعاد استخدامها
```

---

## 🗄 قاعدة البيانات والمخطط (Database Schema)

تستخدم قاعدة البيانات المحلية **SQLite عبر Drift ORM** وتضم أكثر من 45 جدولاً منظمين ومفهرسين بدقة:

### أهم الجداول الرئيسية (Core Tables):
1. `users`, `roles`, `permissions`, `branches` (نظام الأمان والفرع).
2. `customers`, `suppliers` (العملاء والموردون).
3. `categories`, `brands`, `products`, `product_serials` (المنتجات والسيريالات).
4. `invoices`, `invoice_items` (فواتير المبيعات وأصنافها).
5. `purchase_invoices`, `purchase_items` (فواتير المشتريات).
6. `installment_contracts`, `installments`, `installment_payments` (عقود وجداول الأقساط والتحصيلات).
7. `returns`, `return_items` (المرتجعات وموافقاتها).
8. `expense_categories`, `expenses`, `cash_transactions` (الخزينة والمصروفات).
9. `print_templates`, `printer_profiles`, `print_assignments` (محرك الطباعة).
10. `app_settings`, `audit_logs`, `system_logs`, `backups` (إعدادات وسجلات النظام).

---

## 💾 نظام النسخ الاحتياطي ومسارات البيانات (Backup & Data Paths)

صُممت خدمة النسخ الاحتياطي `BackupService` لتعمل بأعلى مستويات الأمان دون فقدان البيانات:

### 1. مسار قاعدة البيانات المحلية (Local Database File Path):
تُخزن قاعدة البيانات محلياً في مسار المستندات الخاص بالمستخدم:
* **Windows Absolute Path**:
  `C:\Users\<Username>\Documents\devixa_erp.db`

### 2. مسار مجلد النسخ الاحتياطية الافتراضي (Default Backups Directory):
* **Default Directory**:
  `C:\Users\<Username>\Documents\devixa_erp_system\backups\`
* **صيغة تسمية ملف النسخة الاحتياطية**:
  `devixa_backup_YYYYMMDD_HHMMSS.db` أو الاسم المخصص المحدد من قبل المستخدم.

### 3. آلية النسخ والاستعادة الآمنة (Safe Backup & Restore Mechanism):
* **النسخ (Create Backup)**: يقوم النظام بإنشاء المجلدات حثياً ونسخ ملف `devixa_erp.db` إلى المسار المستهدف.
* **الاستعادة (Restore Backup)**:
  1. إغلاق الاتصال الحالي بقاعدة البيانات `_db.close()`.
  2. حذف الملف المستهدف إن وجد فوراً لمنع حدوث خطأ الاستبدال المقفل في ويندوز `PathExistsException`.
  3. نسخ ملف النسخة الاحتياطية ومباشرة الاتصال مجدداً.

---

## 🖨 نظام الطباعة والمصمم البصري (Enterprise Printing Subsystem)

النظام مزود بمحرك طباعة ديناميكي يعتمد على Dynamic JSON Schema (`version: 2`):

```text
Presentation UI ──► PrintService ──► PrintManager ──► DynamicDocumentRenderer ──► pw.Document (PDF)
```

### المميزات الرئيسية للطباعة:
* **دعم الورق الحراري (Thermal Receipt 80mm)** لطباعة إيصالات الكاشير السريعة.
* **دعم مقاسات A4 / A5** للفواتير الرسمية وكشوف الحسابات.
* **المصمم البصري (Visual Designer)**: تعديل مواضع وألوان وأحجام مكونات الفاتورة (Header, Items Table, Totals Summary, Signatures, Footer).
* **دعم الخطوط العربية أوفلاين**: دمج خط `Cairo-Regular.ttf` و `Cairo-Bold.ttf` داخل ملفات التطبيق (Bundled Assets) لتضمن الطباعة العربية الصحيحة بدون إنترنت.
* **العلامات المائية الرقمية**: (مدفوع - PAID / مسودة - DRAFT / نسخة - COPY / سري - CONFIDENTIAL).

---

## 🌐 الباك إند والمزامنة السحابية (.NET 9 Backend & Sync)

عند ربط النظام بالخادم السحابي، تعمل محركات المزامنة (Offline-First Sync Engine):

### 🔄 مسارات واجهات المزامنة (Sync Endpoints):
* **`POST /api/v1/sync/push`**: رفع المعاملات المنجزة أوفلاين إلى الخادم السحابي مع معالجة التعارضات عبر `SyncId` الفريد و timestamp.
* **`GET /api/v1/sync/pull`**: سحب المستجدات والبيانات المحدثة من الخادم السحابي إلى التطبيق المحلي.

### 📱 أهم مسارات الـ APIs الأساسية في .NET 9 Backend:

| الـ Controller | المسار (Route) | الـ Method | الوصف والوظيفة |
|---|---|---|---|
| **Auth** | `/api/v1/auth/login` | `POST` | تسجيل الدخول وإرجاع JWT Tokens |
| **Auth** | `/api/v1/auth/me` | `GET` | بيانات المستخدم والصلاحيات والفرع |
| **Products** | `/api/v1/products` | `GET` / `POST` | إدراج وعرض المنتجات والتسعير |
| **Serials** | `/api/v1/serials/track/{serial}` | `GET` | تتبع حركة سيريال محدد كاملة |
| **Purchases**| `/api/v1/purchases` | `POST` | فاتورة شراء جديدة وتسجيل السيريالات للمخزن |
| **Sales** | `/api/v1/sales/cash` | `POST` | إنشاء فاتورة بيع نقدي |
| **Sales** | `/api/v1/sales/installment`| `POST` | إنشاء فاتورة تقسيط وتوليد جدول الأقساط |
| **Installments**| `/api/v1/installments/overdue`| `GET` | قائمة العملاء الأقساط المتأخرة |
| **Installments**| `/api/v1/installments/{id}/pay`| `POST` | تحصيل قسط وإصدار رقم سند |
| **Returns** | `/api/v1/returns` | `POST` | إرجاع فاتورة أو سيريال للمخزن |
| **Customers** | `/api/v1/customers/{id}/statement`| `GET` | كشف حساب العميل التراكمي |

---

## 🗺 مسارات واجهة المستخدم (Frontend App Routes)

يستخدم التطبيق `GoRouter` مع حماية التوجيه التلقائي حسب حالة التسجيل والإعداد الأول:

| مسار الـ Route | الصفحة / الشاشة (Page Widget) | الوصف |
|---|---|---|
| `/` | `SplashPage` | شاشة البداية والتحقق من حالة التطبيق |
| `/setup` | `FirstRunSetupPage` | معالج الإعداد الأول للنظام والشركة |
| `/login` | `LoginPage` | شاشة تسجيل الدخول |
| `/dashboard` | `DashboardPage` | لوحة التحكم الرئيسية ومؤشرات الأداء |
| `/sales` | `SalesPage` | شاشة كاشير نقطة البيع (POS) |
| `/invoices` | `InvoicesListPage` | قائمة فواتير المبيعات |
| `/invoices/:id` | `InvoiceDetailsPage` | تفاصيل فاتورة محددة وطباعتها |
| `/returns` | `ReturnsListPage` | إدارة فواتير المرتجعات |
| `/returns/new` | `ReturnCreatePage` | إنشاء فاتورة مرتجع جديدة |
| `/installments` | `InstallmentsPage` | متابعة وعقود الأقساط والتحصيل |
| `/customers` | `CustomersListPage` | إدارة بيانات العملاء |
| `/customers/:id` | `CustomerProfilePage` | الملف الشخصي وكشف حساب العميل |
| `/products` | `ProductsListPage` | كارت الألواح والمنتجات |
| `/inventory` | `InventoryPage` | إدارة المخزون وحركات الجرد |
| `/serials` | `SerialsListPage` | شاشة البحث وتتبع السيريالات |
| `/suppliers` | `SuppliersListPage` | إدارة بيانات الموردين |
| `/purchases` | `PurchasesListPage` | فواتير الشراء والتوريد |
| `/expenses` | `ExpensesListPage` | إدارة الخزينة والمصروفات |
| `/reports` | `ReportsPage` | تقارير المبيعات والمالية |
| `/users` | `UsersListPage` | إدارة المستخدمين والأدوار |
| `/settings` | `SettingsPage` | إعدادات النظام وإسناد الطابعات والنسخ الاحتياطي |

---

## ⚙️ دليل التنصيب والتشغيل (Setup & Run Guide)

### 1. المتطلبات الأساسية (Prerequisites)
* **Flutter SDK**: الإصدار 3.29.0 أو أحدث.
* **Dart SDK**: الإصدار 3.9.0 أو أحدث.
* **Visual Studio 2022**: مُمكّن به خيار (Desktop development with C++) لتشغيل تطبيق Windows Desktop natively.
* **.NET 9 SDK**: (للتطوير على الباك إند السحابي).
* **Docker Desktop**: (لتشغيل SQL Server 2022 و Redis).

### 2. خطوات تشغيل الفرونت إند (Flutter Application)

1. **استคลون المستودع (Clone Repository)**:
   ```bash
   git clone https://github.com/ayman24h/CRM-System.git
   cd CRM-System
   ```

2. **تنزيل حزم الاعتمادات (Install Dependencies)**:
   ```bash
   flutter pub get
   ```

3. **توليد أكواد قواعد البيانات المترجمة (Run Code Generation)**:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **تشغيل التطبيق في بيئة التطوير (Run Desktop Debug)**:
   ```bash
   flutter run -d windows
   ```

5. **بناء النسخة النهائية للإنتاج (Build Windows Executable Release)**:
   ```bash
   flutter build windows --release
   ```
   * الملف التنفيذي الناتج يكون في المسار:
     `build/windows/x64/runner/Release/devixa_erp_system.exe`

---


## 📂 هيكلية المجلدات بالمشروع (Project Structure)

```text
devixa_erp_system/
├── android/                        # إعدادات منصة أندرويد (مستقبلي)
├── assets/
│   ├── fonts/                      # خطوط Cairo للطباعة العربية أوفلاين
│   └── images/                     # الصور والشعارات الافتراضية
├── docs/
│   ├── DOTNET_BACKEND_SPECIFICATION.md   # المواصفات الفنية المباشرة للباك إند
│   ├── BACKEND_TASK_DISTRIBUTION.md    # خطة توزيع المهام على مطوري الباك إند
│   └── printing_system_docs.md         # التوثيق الهيكلي لمحرك الطباعة
├── lib/
│   ├── app/                        # المسارات والمظهر والإعدادات الكلية
│   ├── core/                       # الخدمات المشتركة، الباركود، النسخ الاحتياطي، والطباعة
│   ├── database/                   # جداول Drift والـ DAOs ومحركات الهجرة
│   ├── features/                   # 19 موديول وظيفي (POS, Installments, Serials...)
│   └── main.dart                   # نقطة الانطلاق الرئيسية للتطبيق
├── windows/                        # إعدادات وتكوين منصة Windows C++ Desktop
├── pubspec.yaml                    # ملف الحزم والخطوط والموارد
└── README.md                       # التوثيق الشامل للنظام
```

---

<p center>
  Developed with ❤️ for <b>Devixa ERP System </b> — Enterprise Hybrid Solution
</p>
