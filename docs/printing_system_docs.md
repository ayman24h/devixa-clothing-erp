# Enterprise Printing System & Visual Template Designer — Technical Documentation

## 1. System Architecture Overview

The AM Tech ERP printing system is designed around a **Component-Based, Schema-Driven Architecture**:

```
Presentation UI / Feature Page
      │
      ▼
PrintService (Central Facade)
      │
      ▼
PrintPreviewDialog (WYSIWYG Preview) / EnterpriseTemplateDesignerDialog (Visual Designer)
      │
      ▼
PrintManager ──► TemplateResolver (Reads PrintTemplates DB row + JSON Schema)
      │
      ▼
DynamicDocumentRenderer + VariableEvaluator
      │ (Substitutes {{placeholders}} & evaluates visibility rules)
      ▼
pw.Document (PDF Engine)
      │
      ▼
PrintingPackageAdapter (Direct Physical Print / Save PDF)
```

---

## 2. Dynamic JSON Schema (`version: 2`)

Every template configuration stored in the `settings` column of the `print_templates` database table conforms to the following schema:

```json
{
  "version": 2,
  "id": "default_sales_invoice",
  "name": "فاتورة مبيعات حديثة",
  "documentType": "sales_invoice",
  "watermark": "NONE",
  "colors": {
    "primaryColor": "#1A365D",
    "secondaryColor": "#2B6CB0",
    "tableHeaderColor": "#1A365D",
    "textColor": "#2D3748",
    "borderColor": "#CBD5E0",
    "alternateRowColor": "#F7FAFC"
  },
  "components": [
    {
      "id": "company_header",
      "type": "company_header",
      "x": 0, "y": 0, "width": 500, "height": 60,
      "visible": true,
      "style": {
        "fontSize": 18,
        "fontWeight": "bold",
        "alignment": "right"
      }
    },
    {
      "id": "customer_info",
      "type": "info_grid",
      "x": 0, "y": 65, "width": 500, "height": 50,
      "visible": true
    },
    {
      "id": "items_table",
      "type": "items_table",
      "x": 0, "y": 120, "width": 500, "height": 200,
      "visible": true
    },
    {
      "id": "totals_summary",
      "type": "totals_summary",
      "x": 280, "y": 330, "width": 220, "height": 90,
      "visible": true
    },
    {
      "id": "signatures",
      "type": "signatures",
      "x": 0, "y": 430, "width": 500, "height": 40,
      "visible": true
    },
    {
      "id": "footer",
      "type": "footer",
      "x": 0, "y": 480, "width": 500, "height": 30,
      "visible": true
    }
  ],
  "customFooter": "شكراً لتعاملكم معنا! البضاعة المباعة ترجع وتستبدل خلال 14 يوماً بموجب الفاتورة."
}
```

---

## 3. Dynamic Variable Substitutions (`VariableEvaluator`)

Templates support string placeholders that evaluate at runtime against document models:

| Placeholder | Resolves To |
|---|---|
| `{{company.name}}` | Company Display Name |
| `{{company.taxNumber}}` | Commercial Tax Register ID |
| `{{invoice.number}}` | Invoice Reference Code |
| `{{invoice.date}}` | Invoice Issued Date |
| `{{invoice.subtotal}}` | Calculated Subtotal Amount |
| `{{invoice.discount}}` | Applied Discount |
| `{{invoice.total}}` | Net Invoice Total |
| `{{invoice.paid}}` | Paid Amount |
| `{{invoice.remaining}}` | Outstanding Balance |
| `{{customer.name}}` | Customer Full Name |
| `{{supplier.name}}` | Supplier Full Name |

---

## 4. Component Types & Visibility Rules

The system supports the following reusable component types:
1. `company_header`: Displays company name, subtitle, and branding divider.
2. `info_grid`: Displays invoice metadata, customer/supplier details, and date.
3. `items_table`: Renders item table with headers (`#`, `المنتج`, `السيريال`, `الكمية`, `السعر`, `الإجمالي`).
4. `totals_summary`: Renders financial breakdown card.
5. `signatures`: Renders recipient and manager signature lines.
6. `footer`: Renders custom footer text, return terms, and policy.
7. `qr_code` & `barcode`: Renders QR / Barcode images.

---

## 5. Watermarks & Digital Signatures

Supported watermark presets in `VisualTemplateSchema`:
- `NONE`: No watermark overlay.
- `PAID`: Displays diagonal semi-transparent "مدفوع - PAID".
- `DRAFT`: Displays diagonal semi-transparent "مسودة - DRAFT".
- `COPY`: Displays diagonal semi-transparent "نسخة - COPY".
- `CONFIDENTIAL`: Displays diagonal semi-transparent "سري - CONFIDENTIAL".

---

## 6. Versioning & Backward Compatibility

- **Schema Versioning**: `version` field (currently `2`).
- Unknown schema versions fall back to `VisualTemplateSchema.defaultSalesInvoice()`.
- Adding new component types or properties requires zero database migrations due to dynamic JSON storage.
