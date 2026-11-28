# ATLAS POS — Client Installation Guide

> **Target:** ATLAS POS System on IIS port 9091
> **Stack:** React SPA (IIS static hosting) + FastAPI backend (Windows Service) + MySQL + SAP B1

---

## Prerequisites

Install the following on the client PC **before** running any setup scripts:

| Component | Version | Download |
|---|---|---|
| Python | 3.11 or 3.12 | https://www.python.org/downloads/ |
| MySQL Server | 8.0+ | https://dev.mysql.com/downloads/mysql/ |
| IIS (Windows Feature) | Built-in | Enabled by `iis_setup.ps1` |
| IIS URL Rewrite Module | 2.1 | https://www.iis.net/downloads/microsoft/url-rewrite |
| IIS ARR Module | 3.0 | https://www.iis.net/downloads/microsoft/application-request-routing |
| NSSM | Latest | https://nssm.cc/download |

> **Important:** Install URL Rewrite and ARR **before** running `iis_setup.ps1`.
> ARR download page may require selecting "x64" installer.

---

## Step 1 — Copy Deployment Package

1. Copy the `ATLAS_DEPLOYMENT` folder to `C:\ATLAS\` on the client PC.
   ```
   C:\ATLAS\
   ├── frontend\        ← React SPA static files
   ├── backend\         ← FastAPI application
   └── iis_setup.ps1
   ```

2. Final expected layout:
   ```
   C:\ATLAS\
   ├── frontend\
   │   ├── index.html
   │   ├── web.config
   │   └── assets\
   ├── backend\
   │   ├── app\
   │   ├── requirements.txt
   │   ├── .env.template
   │   ├── start_backend.bat
   │   └── install_service.bat
   ├── iis_setup.ps1
   ├── firewall_setup.bat
   └── INSTALLATION.md
   ```

---

## Step 2 — Configure Backend Environment

1. Open `C:\ATLAS\backend\.env.template`
2. Copy it to `C:\ATLAS\backend\.env`
3. Fill in ALL `<FILL_IN>` placeholders:

```env
HOST=127.0.0.1
PORT=8000
DEBUG=False
SECRET_KEY=<generate a 32+ char random string>
ALLOWED_ORIGINS=http://localhost:9091,http://<CLIENT_PC_IP>:9091

DATABASE_URL=mysql+pymysql://<DB_USER>:<DB_PASSWORD>@127.0.0.1:3306/<DB_NAME>

SAP_SERVICE_LAYER_URL=http://<SAP_SERVER_IP>:50001/b1s/v1
SAP_COMPANY_DB=<your SAP company DB name>
SAP_USERNAME=manager
SAP_PASSWORD=<your SAP password>
SAP_SSL_VERIFY=False

FINANCE_WRITEBACK_ENABLED=False
GOOGLE_SHEETS_ENABLED=False
```

> **Note:** The backend starts normally even if SAP is unreachable. SAP-dependent
> features will return errors until the SAP connection is restored.

---

## Step 3 — Set Up Python Virtual Environment

Open **Command Prompt** (not PowerShell) as Administrator:

```cmd
cd C:\ATLAS\backend
python -m venv venv
venv\Scripts\pip install --upgrade pip
venv\Scripts\pip install -r requirements.txt
```

> This may take 2–5 minutes depending on network speed.

---

## Step 4 — Set Up IIS

1. Open **PowerShell as Administrator**
2. Run the IIS setup script:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   cd C:\ATLAS
   .\iis_setup.ps1
   ```

3. Verify in IIS Manager:
   - Site **ATLAS** exists and is started
   - Binds to port **9091**
   - Physical path: `C:\ATLAS\frontend`

---

## Step 5 — Set Up MySQL Database

1. Open MySQL Workbench or MySQL CLI
2. Create the database and user:
   ```sql
   CREATE DATABASE atlas_pos CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   CREATE USER 'atlas_user'@'localhost' IDENTIFIED BY 'your_password';
   GRANT ALL PRIVILEGES ON atlas_pos.* TO 'atlas_user'@'localhost';
   FLUSH PRIVILEGES;
   ```
3. Import the database schema:
   ```cmd
   mysql -u atlas_user -p atlas_pos < C:\ATLAS\backend\schema.sql
   ```
   *(If a schema.sql is not provided, run the backend once to auto-create tables via SQLAlchemy)*

---

## Step 6 — Start the Backend

### Option A: Run manually (for testing)

```cmd
cd C:\ATLAS\backend
start_backend.bat
```

Verify at: `http://127.0.0.1:8000/health`

### Option B: Install as Windows Service (recommended for production)

1. Download NSSM, extract `nssm.exe` to `C:\tools\nssm\win64\nssm.exe`
2. Open **Command Prompt as Administrator**:
   ```cmd
   cd C:\ATLAS\backend
   install_service.bat
   ```
3. The service **ATLAS-Backend** will start automatically on boot.

To manage the service:
```cmd
net start ATLAS-Backend
net stop ATLAS-Backend
sc query ATLAS-Backend
```

---

## Step 7 — Open Firewall Port

Run as Administrator (if not already done by `iis_setup.ps1`):

```cmd
C:\ATLAS\firewall_setup.bat
```

---

## Step 8 — Verification

| Test | Expected Result |
|---|---|
| `http://localhost:9091/` | ATLAS dashboard loads |
| `http://localhost:9091/health` | `{"status": "healthy", ...}` JSON |
| `http://localhost:9091/api/v1/...` | API responses (requires backend running) |
| `http://<CLIENT_PC_IP>:9091/` | Accessible from other PCs on the same network |

---

## Troubleshooting

### Backend won't start
- Check `.env` has all required values
- Run `C:\ATLAS\backend\start_backend.bat` manually and read the error
- Check `C:\ATLAS\backend\logs\backend_stderr.log`

### IIS returns 404 on API routes
- Confirm ARR is installed and proxy is enabled
- Check `web.config` is in `C:\ATLAS\frontend\`
- In IIS Manager → Feature View → URL Rewrite should appear

### IIS returns 500 on static files
- Right-click site → Edit Permissions → give IIS_IUSRS read access to `C:\ATLAS\frontend\`

### SAP not connecting
- Verify `SAP_SERVICE_LAYER_URL`, `SAP_COMPANY_DB`, `SAP_USERNAME`, `SAP_PASSWORD` in `.env`
- Test SAP connectivity: `curl http://<SAP_IP>:50001/b1s/v1/$metadata` from client PC
- The backend operates normally without SAP; only SAP-dependent endpoints will fail

### React routing shows 404 on refresh
- Confirm `web.config` is present in `C:\ATLAS\frontend\`
- Confirm URL Rewrite module is installed in IIS

---

## Architecture Reference

```
Client Browser → Port 9091 (IIS)
                     │
                     ├─ /                → C:\ATLAS\frontend\index.html (React SPA)
                     ├─ /assets/*        → C:\ATLAS\frontend\assets\* (static)
                     ├─ /api/v1/*        → http://127.0.0.1:8000/api/v1/* (FastAPI)
                     └─ /health          → http://127.0.0.1:8000/health  (FastAPI)

FastAPI (127.0.0.1:8000) → MySQL (3306) + SAP B1 Service Layer
```

---

## Support

For issues with this deployment, contact your ATLAS system administrator.
Keep `.env` credentials secure — do NOT share this file.
