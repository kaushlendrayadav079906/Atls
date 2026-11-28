"""Application configuration and settings"""

from typing import List
from pydantic_settings import BaseSettings
from pydantic import field_validator, Field


class Settings(BaseSettings):
    """Application settings loaded from environment variables"""
    
    # Application
    APP_NAME: str = "ATLAS Inventory Backend API"
    APP_VERSION: str = "1.0.0"
    DEBUG: bool = False
    LOG_LEVEL: str = "INFO"
    
    # Server
    HOST: str = "0.0.0.0"
    PORT: int = 3000
    
    # CORS
    CORS_ORIGINS: str = "http://localhost:5173"
    
    @field_validator("CORS_ORIGINS")
    @classmethod
    def parse_cors_origins(cls, v: str) -> List[str]:
        """Parse comma-separated CORS origins"""
        return [origin.strip() for origin in v.split(",")]
    
    # Database
    DATABASE_URL: str = ""


    # Rate limiting (requests per minute)
    RATE_LIMIT_GENERAL: str = "120/minute"
    RATE_LIMIT_SALES: str = "30/minute"
    RATE_LIMIT_IMAGES: str = "60/minute"

    # Circuit-breaker
    SAP_CB_THRESHOLD: int = 5
    SAP_CB_RECOVERY_TIMEOUT: float = 30.0

    # JWT Authentication
    SECRET_KEY: str
    REGISTER_MASTER_PASSWORD: str
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 1440  # 24 hours

    # Initial Administrator Setup (Backend .env only, used strictly once during initial bootstrap if no active admin exists)
    ADMIN_EMAIL: str = Field(default="")
    ADMIN_PASSWORD: str = Field(default="", repr=False)
    ADMIN_USERNAME: str = Field(default="")
    ADMIN_NAME: str = Field(default="System Administrator")
    
    # SAP Business One Service Layer
    SAP_SERVICE_LAYER_URL: str

    @field_validator("SAP_SERVICE_LAYER_URL")
    @classmethod
    def clean_sap_service_layer_url(cls, v: str) -> str:
        """Strip trailing slashes and /Login if present"""
        url = v.strip().rstrip("/")
        if url.lower().endswith("/login"):
            url = url[:-6].rstrip("/")
        return url
    SAP_COMPANY_DB: str
    SAP_USERNAME: str
    SAP_PASSWORD: str
    SAP_SSL_VERIFY: bool = False
    SAP_HTTP_TIMEOUT: float = 60.0

    # Optional: Item picture handling.
    # Some SAP setups populate Items.Picture with a filename that is not retrievable
    # through Service Layer. If you have the pictures available on disk (backend runs
    # on the same machine or has a network share), set SAP_PICTURE_BASE_PATH.
    # If pictures are hosted via HTTP, set SAP_PICTURE_BASE_URL.
    SAP_PICTURE_BASE_PATH: str = ""
    SAP_PICTURE_BASE_URL: str = ""
    
    # SAP Defaults
    SAP_DEFAULT_WAREHOUSE: str = "01"
    SAP_DEFAULT_PRICE_LIST: int = 1
    SAP_DEFAULT_CARD_TYPE: str = "C"
    SAP_INCOMING_PAYMENT_SERIES: int | None = None
    # When true, incoming payments are created in background after invoice creation.
    SAP_ASYNC_PAYMENT: bool = True
    # Cache SAP lookups (tax codes, VAT groups, customers) in hours.
    SAP_LOOKUP_CACHE_HOURS: int = 6
    # Retry incoming payment creation on transient failures.
    SAP_PAYMENT_RETRY_ATTEMPTS: int = 3
    SAP_PAYMENT_RETRY_DELAY_SEC: float = 1.5
    
    # Cache Settings (in seconds)
    CACHE_PRODUCTS_TTL: int = 900  # 15 minutes
    CACHE_PRICE_LISTS_TTL: int = 3600  # 1 hour
    CACHE_CUSTOMERS_TTL: int = 1800  # 30 minutes
    CACHE_PRODUCT_IMAGES_TTL: int = 3600  # 1 hour
    
    # Sync Job Settings
    SYNC_PRODUCTS_INTERVAL: int = 900  # 15 minutes
    SYNC_RETRY_ATTEMPTS: int = 3
    SYNC_RETRY_DELAY: int = 60  # seconds
    SAP_STOCK_SYNC_INTERVAL_SECONDS: int = 30  # Live Stock Configuration sync polling interval (seconds)
    SAP_STOCK_SYNC_ENABLED: bool = True  # Enable background automatic live SAP stock synchronization
    
    # Timezone
    TIMEZONE: str = "Asia/Kolkata"

    # Public base URL used for generating absolute URLs in cached payloads
    # (e.g., product image proxy URLs). If empty, code falls back to
    # http://localhost:<PORT>.
    PUBLIC_BASE_URL: str = ""

    # AI Provider Configuration
    AI_PROVIDER: str = "openai"  # "openai" or "gemini"
    OPENAI_API_KEY: str = ""
    OPENAI_MODEL: str = "gpt-4o-mini"
    OPENAI_TIMEOUT: float = 30.0
    OPENAI_BASE_URL: str = ""
    GEMINI_API_KEY: str = ""
    GEMINI_MODEL: str = "gemini-1.5-flash"

    # Safety switch: Controls whether Finance AI and Finance endpoints can write to SAP Service Layer.
    # When False, all SAP write operations (PATCH, POST, PUT, DELETE) are strictly blocked at the backend.
    # Set to False by default; requires explicit administrator authorization to re-enable.
    FINANCE_WRITEBACK_ENABLED: bool = False

    # Email Service Configuration
    EMAIL_PROVIDER: str = "console"  # "smtp", "console", "mock"
    EMAIL_FROM_ADDRESS: str = "noreply@atlas.local"
    EMAIL_FROM_NAME: str = "ATLAS Business Operations"
    COMPANY_SIGNATURE: str = "ATLAS Operations & Accounts Team\nATLAS Retail & Manufacturing"

    # SMTP Configuration (when EMAIL_PROVIDER="smtp")
    SMTP_HOST: str = "localhost"
    SMTP_PORT: int = 587
    SMTP_USER: str = ""
    SMTP_PASSWORD: str = Field(default="", repr=False)
    SMTP_USE_TLS: bool = True
    SMTP_USE_SSL: bool = False
    SMTP_TIMEOUT: float = 15.0

    # Google Sheets Integration Configuration
    GOOGLE_SHEETS_ENABLED: bool = False
    GOOGLE_SERVICE_ACCOUNT_FILE: str = "./secrets/google-service-account.json"
    GOOGLE_SERVICE_ACCOUNT_JSON: str = ""
    GOOGLE_SPREADSHEET_ID: str = ""
    GOOGLE_SHEET_NAME: str = "Stock Configuration"
    GOOGLE_SHEET_HEADER_ROW: int = 1
    GOOGLE_SHEET_DATA_START_ROW: int = 2
    GOOGLE_SHEETS_TIMEOUT: int = 30
    GOOGLE_SHEETS_READ_ONLY: bool = True

    
    class Config:
        env_file = ".env"
        case_sensitive = True
        extra = "ignore"


# Global settings instance
settings = Settings()
