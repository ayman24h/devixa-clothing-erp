# 🏢 دليل التطوير والاحتياجات الفنية لدعم الباك إند (.NET 9 Cloud ERP)
## AM Tech ERP - Technical Architecture & Developer Requirements Document

تعد هذه الوثيقة المرجع الهندسي والفني الكامل للمطورين الاثنين (**2 .NET Backend Developers**) الموكلين ببناء وخوادم الباك إند السحابية لنظام **AM Tech ERP**. الهدف من الوثيقة هو نقل التطبيق من العمل المحلي أوفلاين (Offline Desktop) إلى نظام سحابي هجين متكامل (**Cloud SaaS ERP with Hybrid Offline-First Sync Capability**).

---

## 📐 1. الهيكلية المعمارية للمشروع (Solution Architecture)

يعتمد الباك إند على معمارية **Clean Architecture** المدمجة مع **Domain-Driven Design (DDD)** باستخدام **.NET 9 (ASP.NET Core Web API)** وقاعدة بيانات **SQL Server 2022** أو **PostgreSQL**.

### 🏗 هيكل الـ Solution في C#:
```text
AMTech.ERP.Backend/
├── src/
│   ├── AMTech.Domain/              # الكيانات (Entities), القواعد (Domain Logic), المستندات والأنواع
│   ├── AMTech.Application/         # حالات الاستخدام (Use Cases / CQRS MediatR), DTOs, Validation
│   ├── AMTech.Infrastructure/      # EF Core DbContext, Redis Locking, Repositories, Hangfire, SignalR
│   └── AMTech.Api/                 # Controllers, Middlewares, Swagger, JWT Configuration
├── tests/
│   ├── AMTech.UnitTests/           # اختبارات الوحدة للحسابات والأقساط والسيريالات
│   └── AMTech.IntegrationTests/    # اختبارات الـ APIs والتفاعل مع قواعد البيانات
├── docker-compose.yml              # رفع قاعدة البيانات والـ API و Redis بضغطة زر
└── Dockerfile                      # ملف بناء صورة الـ Container للـ Web API
```

### 🛠 التقنيات المستخدمة (Tech Stack):
* **Framework**: .NET 9 (ASP.NET Core Web API).
* **ORM**: Entity Framework Core 9 (EF Core 9).
* **Database**: SQL Server 2022 (أو PostgreSQL).
* **Caching & Distributed Locks**: Redis (باستخدام StackExchange.Redis أو RedLock.net لمنع البيع المتزامن لنفس السيريال).
* **Background Jobs**: Hangfire (لحساب الأقساط المتأخرة، التنبيهات، والنسخ الاحتياطي السحابي).
* **Real-time Hubs**: SignalR Core (لتحديث الكاشير والفرع بالمدفوعات والمبيعات فورياً).
* **Auth**: ASP.NET Core Identity مع JWT Access Token (مدة 15 دقيقة) و Refresh Token (مدة 7 أيام).
* **Validation**: FluentValidation.
* **CQRS / Pipeline**: MediatR.

---

## 👥 2. خطة توزيع المهام والمسؤوليات (Work Breakdown Structure - WBS)

تم تقسيم العمل بالتساوي بين المطورين الاثنين لتفادي تضارب الكود وسرعة الإنجاز:

```mermaid
graph TD
    A[نظام AM Tech ERP - .NET 9] --> B[👨‍💻 Backend Engineer 1: Core ERP & Financial Engine]
    A --> C[👨‍💻 Backend Engineer 2: Inventory, Serials & Operations]

    B --> B1[الهوية، التوكناتJWT والدور والصلاحيات RBAC]
    B --> B2[معمارية تعدد الفروع والشركات Multi-Tenant / Multi-Branch]
    B --> B3[محرك المبيعات ونقطة البيع الكاش والتقسيط Sales POS Engine]
    B --> B4[خوارزمية حساب وتوزيع الأقساط والربح Installment Amortization]
    B --> B5[إدارة الخزينة والمصروفات Treasury & Expenses]
    B --> B6[التنبيهات الفورية عبر SignalR Hubs]

    C --> C1[إدارة المنتجات، التصنيفات وفئات الأسعار Products Catalog]
    C --> C2[دورة حياة أرقام السيريالات IMEI/Serial Lifecycle Engine]
    C --> C3[المشتريات وفواتير الموردين والرفع الجماعي للسيريالات]
    C --> C4[حركات الجرد والتعديلات والتحويلات بين الفروع Stock Transfers]
    C --> C5[كشف حساب العملاء والموردين Customer/Supplier Ledger]
    C --> C6[نظام المرتجعات وواجهات المزامنة أوفلاين/أونلاين Sync APIs]
```

---

## 💽 3. تصميم قواعد البيانات والكيانات (EF Core DbContext & Entities)

تتطابق قواعد البيانات السحابية مع جداول SQLite المحلية البالغة 45+ جدولاً، مع إضافة حقول المزامنة، الكيان المؤسسي (`TenantId`)، ومؤشرات الأداء.

### 🔑 أصل العلاقات والكيانات (C# Entity Models):

#### 1. كيانات الأمان والمستخدمين والفروع (Auth & Multi-Tenant):
```csharp
namespace AMTech.Domain.Entities;

public class Tenant
{
    public Guid Id { get; set; }
    public string CompanyName { get; set; } = string.Empty;
    public string TaxNumber { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public bool IsActive { get; set; } = true;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<Branch> Branches { get; set; } = new List<Branch>();
}

public class Branch
{
    public int Id { get; set; }
    public Guid TenantId { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string? Phone { get; set; }
    public string? Address { get; set; }
    public string Status { get; set; } = "active";
    public bool IsDeleted { get; set; } = false;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Tenant Tenant { get; set; } = null!;
    public ICollection<User> Users { get; set; } = new List<User>();
}

public class User
{
    public int Id { get; set; }
    public Guid TenantId { get; set; }
    public int? BranchId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string? Phone { get; set; }
    public string Status { get; set; } = "active";
    public DateTime? LastLogin { get; set; }
    public bool IsDeleted { get; set; } = false;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Branch? Branch { get; set; }
    public ICollection<UserRole> UserRoles { get; set; } = new List<UserRole>();
}
```

#### 2. كيانات المنتجات وتتبع السيريالات (Products & Serial Engine):
```csharp
namespace AMTech.Domain.Entities;

public enum SerialStatus
{
    Available = 0,
    Reserved = 1,
    Sold = 2,
    Returned = 3,
    Damaged = 4,
    Lost = 5
}

public class Product
{
    public int Id { get; set; }
    public Guid TenantId { get; set; }
    public string Code { get; set; } = string.Empty;
    public int? CategoryId { get; set; }
    public int? BrandId { get; set; }
    public string Name { get; set; } = string.Empty;
    public decimal PurchasePrice { get; set; }
    public decimal CashPrice { get; set; }
    public decimal InstallmentPrice { get; set; }
    public int WarrantyMonths { get; set; }
    public int MinStock { get; set; } = 5;
    public string Status { get; set; } = "active";
    public bool IsDeleted { get; set; } = false;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<ProductSerial> ProductSerials { get; set; } = new List<ProductSerial>();
}

public class ProductSerial
{
    public int Id { get; set; }
    public Guid TenantId { get; set; }
    public string SerialNumber { get; set; } = string.Empty;
    public string Barcode { get; set; } = string.Empty;
    public int ProductId { get; set; }
    public int? BranchId { get; set; }
    public DateTime? PurchaseDate { get; set; }
    public DateTime? SaleDate { get; set; }
    public DateTime? WarrantyExpiration { get; set; }
    public SerialStatus Status { get; set; } = SerialStatus.Available;
    public int? InvoiceId { get; set; }
    public int? CustomerId { get; set; }
    public bool IsDeleted { get; set; } = false;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? UpdatedAt { get; set; }

    public Product Product { get; set; } = null!;
    public Branch? Branch { get; set; }
}
```

#### 3. كيانات الفواتير والبيع والتقسيط (Sales & Installments Engine):
```csharp
namespace AMTech.Domain.Entities;

public class Invoice
{
    public int Id { get; set; }
    public Guid TenantId { get; set; }
    public string InvoiceNumber { get; set; } = string.Empty;
    public DateTime InvoiceDate { get; set; } = DateTime.UtcNow;
    public int? CustomerId { get; set; }
    public int? BranchId { get; set; }
    public int? EmployeeId { get; set; }
    public string Type { get; set; } = "cash"; // cash | installment
    public decimal Subtotal { get; set; }
    public decimal Discount { get; set; }
    public decimal Paid { get; set; }
    public decimal Remaining { get; set; }
    public decimal Total { get; set; }
    public string Status { get; set; } = "active"; // active | cancelled | returned
    public bool IsDeleted { get; set; } = false;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Customer? Customer { get; set; }
    public ICollection<InvoiceItem> InvoiceItems { get; set; } = new List<InvoiceItem>();
    public InstallmentContract? InstallmentContract { get; set; }
}

public class InstallmentContract
{
    public int Id { get; set; }
    public Guid TenantId { get; set; }
    public string ContractNumber { get; set; } = string.Empty;
    public int InvoiceId { get; set; }
    public int CustomerId { get; set; }
    public decimal DownPayment { get; set; }
    public decimal RemainingAmount { get; set; }
    public int InstallmentCount { get; set; }
    public decimal MonthlyAmount { get; set; }
    public DateTime FirstDueDate { get; set; }
    public DateTime LastDueDate { get; set; }
    public string Status { get; set; } = "active"; // active | completed | defaulted | cancelled
    public int? BranchId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Invoice Invoice { get; set; } = null!;
    public Customer Customer { get; set; } = null!;
    public ICollection<Installment> Installments { get; set; } = new List<Installment>();
}

public class Installment
{
    public int Id { get; set; }
    public int ContractId { get; set; }
    public int InstallmentNumber { get; set; }
    public DateTime DueDate { get; set; }
    public decimal Amount { get; set; }
    public decimal PaidAmount { get; set; }
    public DateTime? PaymentDate { get; set; }
    public string Status { get; set; } = "pending"; // pending | paid | late | cancelled

    public InstallmentContract Contract { get; set; } = null!;
    public ICollection<InstallmentPayment> Payments { get; set; } = new List<InstallmentPayment>();
}
```

---

## 🌐 4. مواصفات الـ RESTful APIs التفصيلية (API Contracts & Controllers)

تتبع الأربطة المعايير العالمية مع استخدام الإصدارات `/api/v1/`.

### 📱 قائمة الـ Controllers والـ Endpoints الأساسية:

| الـ Controller | المسار (Route) | الـ Method | الوصف والوظيفة |
|---|---|---|---|
| **Auth** | `/api/v1/auth/login` | `POST` | تسجيل الدخول وإرجاع JWT Access & Refresh Tokens |
| **Auth** | `/api/v1/auth/refresh` | `POST` | تجديد الـ Token قبل انتهائه |
| **Auth** | `/api/v1/auth/me` | `GET` | بيانات المستخدم الصريحة والفرع والصلاحيات |
| **Products** | `/api/v1/products` | `GET` / `POST` | عرض وإضافة المنتجات والتسعير والضمان |
| **Serials** | `/api/v1/serials/track/{serial}` | `GET` | تتبع سيريال محدد (تاريخ الشراء، الفاتورة، العميل) |
| **Serials** | `/api/v1/serials/generate` | `POST` | توليد سيريالات تلقائية ببادئات مخصصة (Prefix Engine) |
| **Purchases**| `/api/v1/purchases` | `POST` | إدخال فاتورة شراء جديدة وتسجيل السيريالات للمخزن |
| **Sales** | `/api/v1/sales/cash` | `POST` | إنشاء فاتورة بيع نقدي وتأكيد السيريالات مباعة |
| **Sales** | `/api/v1/sales/installment`| `POST` | إنشاء فاتورة تقسيط وتوليد جدول الأقساط فورياً |
| **Installments**| `/api/v1/installments/overdue`| `GET` | قائمة العملاء الأقساط المتأخرة وتنبيهات التحصيل |
| **Installments**| `/api/v1/installments/{id}/pay`| `POST` | تحصيل قسط (كلي أو جزئي) وإصدار رقم سند |
| **Returns** | `/api/v1/returns` | `POST` | مرجوع فاتورة أو سيريال وتحديث حركته للمخزن فورياً |
| **Customers** | `/api/v1/customers/{id}/statement`| `GET` | كشف حساب العميل التراكمي (فواتير، أقساط، متبقي) |
| **Sync** | `/api/v1/sync/push` | `POST` | رفع العمليات المحلية المسجلة أوفلاين للـ Cloud |
| **Sync** | `/api/v1/sync/pull` | `GET` | سحب البيانات الحديثة المطورة من الـ Cloud للعميل |

### 📝 مثال نموذج DTO لـ إنشاء فاتورة مبيعات تقسيط (Installment Invoice Request DTO):

```json
// POST /api/v1/sales/installment
{
  "customerId": 14,
  "branchId": 1,
  "discount": 100.00,
  "downPayment": 2000.00,
  "installmentCount": 12,
  "profitRate": 15.0,
  "firstDueDate": "2026-08-01T00:00:00Z",
  "items": [
    {
      "productId": 5,
      "serialNumber": "SN-DEL-2026-0941",
      "price": 12000.00
    }
  ]
}
```

---

## 🧠 5. الخوارزميات وقواعد العمل بالـ C# (Core Business Logic Implementations)

### 1️⃣ خوارزمية القفل المتزامن لمنع بيع السيريال مرتين (Redis Concurrency Control):
في الأنظمة التي تضم أكثر من كاشير أونلاين، قد يحاول كاشيران اختيار نفس رقم السيريال في نفس اللحظة. يطبق الباك إند القفل المتزامن عبر **Redis Distributed Locks**:

```csharp
namespace AMTech.Infrastructure.Services;

public class SerialLockService(IConnectionMultiplexer redis)
{
    public async Task<bool> ExecuteWithSerialLockAsync(string serialNumber, Func<Task> action)
    {
        var db = redis.GetDatabase();
        string lockKey = $"lock:serial:{serialNumber}";
        string lockValue = Guid.NewGuid().ToString();

        // حجز السيريال لمدة 10 ثوانٍ لحين اتمام المعاملة
        bool isAcquired = await db.StringSetAsync(lockKey, lockValue, TimeSpan.FromSeconds(10), When.NotExists);

        if (!isAcquired)
            throw new InvalidOperationException($"السيريال رقم ({serialNumber}) قيد المعالجة بواسطة كاشير آخر حالياً.");

        try
        {
            await action();
            return true;
        }
        finally
        {
            // فك القفل بأمان
            var script = "if redis.call('get', KEYS[1]) == ARGV[1] then return redis.call('del', KEYS[1]) else return 0 end";
            await db.ScriptEvaluateAsync(script, new RedisKey[] { lockKey }, new RedisValue[] { lockValue });
        }
    }
}
```

### 2️⃣ خوارزمية حساب الأقساط المستحقة والأرباح (Installment Amortization Engine):
تقوم هذه الخوارزمية بحساب المتبقي، إضافة الفائدة، وتوليد مواعيد الاستحقاقات الشهرية:

```csharp
namespace AMTech.Application.Services;

public class InstallmentCalculator
{
    public static (decimal MonthlyAmount, decimal TotalProfit, List<(int Num, DateTime Date, decimal Amount)> Schedule) Calculate(
        decimal totalAmount,
        decimal downPayment,
        double annualProfitRate,
        int months,
        DateTime firstDueDate)
    {
        decimal remainingPrincipal = totalAmount - downPayment;
        decimal totalProfit = remainingPrincipal * (decimal)(annualProfitRate / 100.0);
        decimal totalDebt = remainingPrincipal + totalProfit;
        decimal monthlyAmount = Math.Round(totalDebt / months, 2);

        var schedule = new List<(int, DateTime, decimal)>();
        decimal accumulated = 0;

        for (int i = 1; i <= months; i++)
        {
            DateTime dueDate = firstDueDate.AddMonths(i - 1);
            decimal currentInstallment = (i == months) ? (totalDebt - accumulated) : monthlyAmount;
            schedule.Add((i, dueDate, currentInstallment));
            accumulated += currentInstallment;
        }

        return (monthlyAmount, totalProfit, schedule);
    }
}
```

### 3️⃣ خوارزمية المزامنة أوفلاين/أونلاين (Offline-First Sync Engine):
تسمح للتطبيقات في المحلات بالعمل عند انقطاع الإنترنت، وعند عودة الاتصال ترسل المعاملات المحلية بالترتيب التاريخي مع معالجة التعارض بأسلوب **Server-Wins / Timestamp Priority**:

```csharp
namespace AMTech.Application.Services;

public class SyncService
{
    public async Task<SyncResponseDto> ProcessPushSyncAsync(Guid tenantId, List<SyncPayloadDto> localPayloads)
    {
        var response = new SyncResponseDto();
        foreach (var item in localPayloads.OrderBy(x => x.CreatedAt))
        {
            try
            {
                // التحقق هل تم معالجة المعاملة سابقاً عبر Unique SyncId
                if (await _db.SyncLogs.AnyAsync(x => x.SyncId == item.SyncId))
                {
                    response.AlreadyProcessedCount++;
                    continue;
                }

                // تنفيذ المعاملة حسيا في قاعدة البيانات
                await ProcessSingleSyncPayloadAsync(tenantId, item);
                
                _db.SyncLogs.Add(new SyncLog { SyncId = item.SyncId, TenantId = tenantId, ProcessedAt = DateTime.UtcNow });
                await _db.SaveChangesAsync();
                response.SuccessCount++;
            }
            catch (Exception ex)
            {
                response.Errors.Add(new SyncErrorDto { SyncId = item.SyncId, ErrorMessage = ex.Message });
            }
        }
        return response;
    }
}
```

---

## 📡 6. التنبيهات الفورية (SignalR Hubs)

يُنشئ المطور الأول Hub للاتصال الحي باسم `NotificationHub`:

* **Event Names**:
  * `ReceivePaymentNotification`: تنبيه فور تحصيل قسط من أي فرع.
  * `LowStockAlert`: تنبيه أمين المخزن بنقص كمية منتج عن `min_stock`.
  * `OverdueInstallmentReminder`: تنبيه قسم المتابعة بالأقساط المتبقية البالغة تاريخ الاستحقاق.

---

## ⏰ 7. المهام الخلفية التلقائية (Hangfire Recurring Jobs)

يتم ضبط مهام Hangfire في `AMTech.Infrastructure`:

1. **`CheckOverdueInstallmentsJob`**: تعمل يومياً الساعة 12:00 منتصف الليل لتعديل حالة الأقساط المستحقة التي لم تدفع من `pending` إلى `late`.
2. **`InventoryLowStockDigestJob`**: ترسل تقريراً يومياً عبر البريد الإلكتروني للمدير بأسماء المنتجات القريبة من النفاذ.

---

## 🐳 8. بيئة التشغيل والحاويات (Docker & Deployment)

يتم رفع الباك إند بالكامل عبر `docker-compose.yml`:

```yaml
version: '3.8'

services:
  amtech-db:
    image: mcr.microsoft.com/mssql/server:2022-latest
    container_name: amtech_sqlserver
    environment:
      - ACCEPT_EULA=Y
      - MSSQL_SA_PASSWORD=YourSecurePassword123!
    ports:
      - "1433:1433"

  amtech-redis:
    image: redis:alpine
    container_name: amtech_redis
    ports:
      - "6379:6379"

  amtech-api:
    build:
      context: .
      dockerfile: Dockerfile
    container_name: amtech_webapi
    environment:
      - ConnectionStrings__DefaultConnection=Server=amtech-db;Database=AMTechCloudErp;User Id=sa;Password=YourSecurePassword123!;TrustServerCertificate=True;
      - ConnectionStrings__Redis=amtech-redis:6379
    ports:
      - "5000:80"
    depends_on:
      - amtech-db
      - amtech-redis
```

---

## 🎯 ملخص التوصيات وتسليم المشروع

1. **الخطوة الأولى للمطورين**: استلام هذا الملف + ملف `README.md` الخاص بالمشروع الحالي للتعرف على كود التطبيق في Flutter.
2. **الخطوة الثانية**: إنشاء الـ Solution في Visual Studio 2022 / JetBrains Rider وبناء الـ Entities والمواصفات بنفس الأسماء الموضحة هنا لضمان التطابق 100%.
3. **الخطوة الثالثة**: رفع الـ API على خادم تجريبي (Staging Environment) واختبار المزامنة مع تطبيق Flutter.
