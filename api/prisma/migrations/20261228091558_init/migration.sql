-- citext: emails that ignore capital letters. vector: product search.
CREATE EXTENSION IF NOT EXISTS citext;
CREATE EXTENSION IF NOT EXISTS vector;

-- CreateEnum
CREATE TYPE "OrganizationStatus" AS ENUM ('active', 'suspended', 'closed');

-- CreateEnum
CREATE TYPE "UserStatus" AS ENUM ('invited', 'active', 'disabled');

-- CreateEnum
CREATE TYPE "Role" AS ENUM ('consumer', 'merchant_owner', 'catalogue_manager', 'business_requester', 'purchase_approver', 'supplier', 'platform_operator');

-- CreateEnum
CREATE TYPE "MerchantStatus" AS ENUM ('registered', 'details_complete', 'under_review', 'active', 'paused', 'closed');

-- CreateEnum
CREATE TYPE "AttributeSource" AS ENUM ('feed', 'merchant', 'operator', 'suggestion');

-- CreateEnum
CREATE TYPE "AttributeStatus" AS ENUM ('suggested', 'confirmed');

-- CreateEnum
CREATE TYPE "OfferStatus" AS ENUM ('draft', 'active', 'hidden', 'paused');

-- CreateEnum
CREATE TYPE "FeedKind" AS ENUM ('full', 'changes');

-- CreateEnum
CREATE TYPE "FeedRunMode" AS ENUM ('test', 'live');

-- CreateEnum
CREATE TYPE "FeedRunStatus" AS ENUM ('running', 'done', 'stopped', 'failed');

-- CreateEnum
CREATE TYPE "QuoteStatus" AS ENUM ('quoted', 'approved', 'payment_pending', 'paid', 'ordered', 'expired', 'failed', 'cancelled');

-- CreateEnum
CREATE TYPE "ApprovalStatus" AS ENUM ('requested', 'approved', 'declined', 'cancelled');

-- CreateEnum
CREATE TYPE "PaymentStatus" AS ENUM ('succeeded', 'failed');

-- CreateEnum
CREATE TYPE "OrderStatus" AS ENUM ('ordered', 'accepted', 'packed', 'shipped', 'delivered', 'cancelled');

-- CreateEnum
CREATE TYPE "ReturnSolution" AS ENUM ('replace', 'refund', 'repair');

-- CreateEnum
CREATE TYPE "ReturnStatus" AS ENUM ('requested', 'approved', 'rejected', 'closed');

-- CreateEnum
CREATE TYPE "AgentAppStatus" AS ENUM ('pending', 'approved', 'stopped');

-- CreateEnum
CREATE TYPE "ApprovalMode" AS ENUM ('every', 'above_amount');

-- CreateEnum
CREATE TYPE "CallDecision" AS ENUM ('allowed', 'refused');

-- CreateEnum
CREATE TYPE "SpendState" AS ENUM ('open', 'spent', 'released');

-- CreateEnum
CREATE TYPE "RfqStatus" AS ENUM ('draft', 'sent', 'comparing', 'waiting_for_approval', 'awarded', 'cancelled');

-- CreateEnum
CREATE TYPE "PurchaseOrderStatus" AS ENUM ('waiting_for_approval', 'sent', 'partly_received', 'received', 'cancelled');

-- CreateTable
CREATE TABLE "organization" (
    "id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "timezone" TEXT NOT NULL DEFAULT 'Asia/Kolkata',
    "settings" JSONB NOT NULL DEFAULT '{}',
    "status" "OrganizationStatus" NOT NULL DEFAULT 'active',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "organization_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "app_user" (
    "id" UUID NOT NULL,
    "organization_id" UUID NOT NULL,
    "email" CITEXT NOT NULL,
    "full_name" TEXT NOT NULL,
    "password_hash" TEXT NOT NULL,
    "roles" "Role"[],
    "status" "UserStatus" NOT NULL DEFAULT 'active',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "app_user_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "audit_event" (
    "id" UUID NOT NULL,
    "organization_id" UUID NOT NULL,
    "occurred_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "actor_id" UUID,
    "action" TEXT NOT NULL,
    "object_type" TEXT NOT NULL,
    "object_id" UUID NOT NULL,
    "before" JSONB,
    "after" JSONB,
    "request_id" TEXT,

    CONSTRAINT "audit_event_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "idempotency_key" (
    "organization_id" UUID NOT NULL,
    "key" TEXT NOT NULL,
    "request_hash" TEXT NOT NULL,
    "response" JSONB,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "idempotency_key_pkey" PRIMARY KEY ("organization_id","key")
);

-- CreateTable
CREATE TABLE "merchant" (
    "id" UUID NOT NULL,
    "organization_id" UUID NOT NULL,
    "legal_name" TEXT NOT NULL,
    "trade_name" TEXT NOT NULL,
    "gstin" TEXT,
    "pin_code" TEXT NOT NULL,
    "return_days" INTEGER NOT NULL DEFAULT 7,
    "return_rule" TEXT NOT NULL,
    "reliability" INTEGER,
    "status" "MerchantStatus" NOT NULL DEFAULT 'registered',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "merchant_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "delivery_rule" (
    "id" UUID NOT NULL,
    "merchant_id" UUID NOT NULL,
    "pin_from" TEXT NOT NULL,
    "pin_to" TEXT NOT NULL,
    "days" INTEGER NOT NULL,
    "charge_paise" BIGINT NOT NULL,
    "free_from_paise" BIGINT,

    CONSTRAINT "delivery_rule_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "category" (
    "id" UUID NOT NULL,
    "slug" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "parent_id" UUID,

    CONSTRAINT "category_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "product" (
    "id" UUID NOT NULL,
    "category_id" UUID NOT NULL,
    "title" TEXT NOT NULL,
    "description" TEXT,
    "brand" TEXT NOT NULL,
    "model" TEXT NOT NULL,
    "gtin" TEXT,
    "country_of_origin" TEXT NOT NULL DEFAULT 'India',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "product_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "product_attribute" (
    "id" UUID NOT NULL,
    "product_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "value" JSONB NOT NULL,
    "unit" TEXT,
    "source" "AttributeSource" NOT NULL,
    "status" "AttributeStatus" NOT NULL,

    CONSTRAINT "product_attribute_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "variant" (
    "id" UUID NOT NULL,
    "product_id" UUID NOT NULL,
    "name" TEXT NOT NULL,

    CONSTRAINT "variant_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "offer" (
    "id" UUID NOT NULL,
    "merchant_id" UUID NOT NULL,
    "variant_id" UUID NOT NULL,
    "sku" TEXT NOT NULL,
    "price_paise" BIGINT NOT NULL,
    "mrp_paise" BIGINT NOT NULL,
    "stock" INTEGER NOT NULL,
    "stock_as_of" TIMESTAMPTZ NOT NULL,
    "moq" INTEGER NOT NULL DEFAULT 1,
    "status" "OfferStatus" NOT NULL DEFAULT 'draft',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "offer_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "price_step" (
    "id" UUID NOT NULL,
    "offer_id" UUID NOT NULL,
    "min_quantity" INTEGER NOT NULL,
    "price_paise" BIGINT NOT NULL,

    CONSTRAINT "price_step_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "feed" (
    "id" UUID NOT NULL,
    "merchant_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "mapping" JSONB NOT NULL DEFAULT '{}',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "feed_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "feed_run" (
    "id" UUID NOT NULL,
    "feed_id" UUID NOT NULL,
    "file_sha256" TEXT NOT NULL,
    "kind" "FeedKind" NOT NULL,
    "mode" "FeedRunMode" NOT NULL,
    "status" "FeedRunStatus" NOT NULL DEFAULT 'running',
    "rows_total" INTEGER NOT NULL DEFAULT 0,
    "rows_changed" INTEGER NOT NULL DEFAULT 0,
    "rows_rejected" INTEGER NOT NULL DEFAULT 0,
    "started_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "finished_at" TIMESTAMPTZ,

    CONSTRAINT "feed_run_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "feed_row_error" (
    "id" UUID NOT NULL,
    "feed_run_id" UUID NOT NULL,
    "row_number" INTEGER NOT NULL,
    "sku" TEXT,
    "field" TEXT NOT NULL,
    "reason" TEXT NOT NULL,
    "raw_row" JSONB NOT NULL,

    CONSTRAINT "feed_row_error_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "quote" (
    "id" UUID NOT NULL,
    "buyer_id" UUID NOT NULL,
    "agent_profile_id" UUID,
    "offer_id" UUID NOT NULL,
    "quantity" INTEGER NOT NULL,
    "deliver_to" TEXT NOT NULL,
    "arrives_on" DATE NOT NULL,
    "lines" JSONB NOT NULL,
    "total_paise" BIGINT NOT NULL,
    "content_hash" TEXT NOT NULL,
    "status" "QuoteStatus" NOT NULL DEFAULT 'quoted',
    "expires_at" TIMESTAMPTZ NOT NULL,
    "replaces_quote_id" UUID,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "quote_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "stock_reservation" (
    "id" UUID NOT NULL,
    "offer_id" UUID NOT NULL,
    "quote_id" UUID NOT NULL,
    "quantity" INTEGER NOT NULL,
    "expires_at" TIMESTAMPTZ NOT NULL,
    "released_at" TIMESTAMPTZ,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "stock_reservation_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "approval" (
    "id" UUID NOT NULL,
    "quote_id" UUID NOT NULL,
    "status" "ApprovalStatus" NOT NULL DEFAULT 'requested',
    "decided_by_id" UUID,
    "total_paise" BIGINT NOT NULL,
    "snapshot" JSONB NOT NULL,
    "requested_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "decided_at" TIMESTAMPTZ,

    CONSTRAINT "approval_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "customer_order" (
    "id" UUID NOT NULL,
    "order_no" TEXT NOT NULL,
    "quote_id" UUID NOT NULL,
    "buyer_id" UUID NOT NULL,
    "merchant_id" UUID NOT NULL,
    "snapshot" JSONB NOT NULL,
    "total_paise" BIGINT NOT NULL,
    "status" "OrderStatus" NOT NULL DEFAULT 'ordered',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "customer_order_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "payment_event" (
    "id" UUID NOT NULL,
    "provider_event_id" TEXT NOT NULL,
    "quote_id" UUID NOT NULL,
    "order_id" UUID,
    "status" "PaymentStatus" NOT NULL,
    "amount_paise" BIGINT NOT NULL,
    "received_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "payment_event_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "shipment" (
    "id" UUID NOT NULL,
    "order_id" UUID NOT NULL,
    "tracking_number" TEXT,
    "shipped_at" TIMESTAMPTZ,
    "delivered_at" TIMESTAMPTZ,

    CONSTRAINT "shipment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "return_request" (
    "id" UUID NOT NULL,
    "order_id" UUID NOT NULL,
    "reason" TEXT NOT NULL,
    "solution" "ReturnSolution" NOT NULL,
    "status" "ReturnStatus" NOT NULL DEFAULT 'requested',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "return_request_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agent_app" (
    "id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "developer" TEXT NOT NULL,
    "contact_email" TEXT NOT NULL,
    "status" "AgentAppStatus" NOT NULL DEFAULT 'pending',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "agent_app_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agent_profile" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "agent_app_id" UUID NOT NULL,
    "scopes" TEXT[],
    "category_ids" UUID[],
    "per_order_paise" BIGINT NOT NULL,
    "monthly_paise" BIGINT NOT NULL,
    "approval_mode" "ApprovalMode" NOT NULL DEFAULT 'every',
    "expires_at" TIMESTAMPTZ NOT NULL,
    "revoked_at" TIMESTAMPTZ,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "agent_profile_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agent_call" (
    "id" UUID NOT NULL,
    "agent_profile_id" UUID NOT NULL,
    "tool" TEXT NOT NULL,
    "arguments" JSONB NOT NULL,
    "decision" "CallDecision" NOT NULL,
    "reason" TEXT,
    "duration_ms" INTEGER NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "agent_call_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "agent_spend" (
    "id" UUID NOT NULL,
    "agent_profile_id" UUID NOT NULL,
    "quote_id" UUID NOT NULL,
    "amount_paise" BIGINT NOT NULL,
    "state" "SpendState" NOT NULL DEFAULT 'open',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "agent_spend_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "rfq" (
    "id" UUID NOT NULL,
    "organization_id" UUID NOT NULL,
    "rfq_no" TEXT NOT NULL,
    "specification" JSONB NOT NULL,
    "quantity" INTEGER NOT NULL,
    "unit" TEXT NOT NULL,
    "required_by" DATE NOT NULL,
    "answer_by" TIMESTAMPTZ NOT NULL,
    "weight_price" INTEGER NOT NULL,
    "weight_speed" INTEGER NOT NULL,
    "weight_reliability" INTEGER NOT NULL,
    "status" "RfqStatus" NOT NULL DEFAULT 'draft',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "rfq_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "supplier_quote" (
    "id" UUID NOT NULL,
    "rfq_id" UUID NOT NULL,
    "merchant_id" UUID NOT NULL,
    "version_no" INTEGER NOT NULL DEFAULT 1,
    "unit_price_paise" BIGINT NOT NULL,
    "freight_paise" BIGINT NOT NULL,
    "delivery_days" INTEGER NOT NULL,
    "valid_until" DATE NOT NULL,
    "submitted_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "is_late" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "supplier_quote_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "purchase_order" (
    "id" UUID NOT NULL,
    "po_no" TEXT NOT NULL,
    "rfq_id" UUID NOT NULL,
    "supplier_quote_id" UUID NOT NULL,
    "reason" TEXT NOT NULL,
    "total_paise" BIGINT NOT NULL,
    "requested_by_id" UUID NOT NULL,
    "approved_by_id" UUID,
    "status" "PurchaseOrderStatus" NOT NULL DEFAULT 'waiting_for_approval',
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "purchase_order_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "goods_receipt" (
    "id" UUID NOT NULL,
    "purchase_order_id" UUID NOT NULL,
    "accepted" INTEGER NOT NULL,
    "rejected" INTEGER NOT NULL DEFAULT 0,
    "received_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "goods_receipt_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "app_user_email_key" ON "app_user"("email");

-- CreateIndex
CREATE INDEX "app_user_organization_id_idx" ON "app_user"("organization_id");

-- CreateIndex
CREATE INDEX "audit_event_organization_id_occurred_at_idx" ON "audit_event"("organization_id", "occurred_at");

-- CreateIndex
CREATE INDEX "audit_event_object_type_object_id_idx" ON "audit_event"("object_type", "object_id");

-- CreateIndex
CREATE UNIQUE INDEX "merchant_organization_id_key" ON "merchant"("organization_id");

-- CreateIndex
CREATE UNIQUE INDEX "merchant_gstin_key" ON "merchant"("gstin");

-- CreateIndex
CREATE INDEX "delivery_rule_merchant_id_idx" ON "delivery_rule"("merchant_id");

-- CreateIndex
CREATE UNIQUE INDEX "category_slug_key" ON "category"("slug");

-- CreateIndex
CREATE INDEX "product_category_id_idx" ON "product"("category_id");

-- CreateIndex
CREATE INDEX "product_gtin_idx" ON "product"("gtin");

-- CreateIndex
CREATE UNIQUE INDEX "product_attribute_product_id_name_key" ON "product_attribute"("product_id", "name");

-- CreateIndex
CREATE UNIQUE INDEX "variant_product_id_name_key" ON "variant"("product_id", "name");

-- CreateIndex
CREATE INDEX "offer_variant_id_status_price_paise_idx" ON "offer"("variant_id", "status", "price_paise");

-- CreateIndex
CREATE INDEX "offer_stock_as_of_idx" ON "offer"("stock_as_of");

-- CreateIndex
CREATE UNIQUE INDEX "offer_merchant_id_sku_key" ON "offer"("merchant_id", "sku");

-- CreateIndex
CREATE UNIQUE INDEX "price_step_offer_id_min_quantity_key" ON "price_step"("offer_id", "min_quantity");

-- CreateIndex
CREATE UNIQUE INDEX "feed_merchant_id_name_key" ON "feed"("merchant_id", "name");

-- CreateIndex
CREATE INDEX "feed_run_feed_id_started_at_idx" ON "feed_run"("feed_id", "started_at");

-- CreateIndex
CREATE INDEX "feed_run_file_sha256_idx" ON "feed_run"("file_sha256");

-- CreateIndex
CREATE INDEX "feed_row_error_feed_run_id_idx" ON "feed_row_error"("feed_run_id");

-- CreateIndex
CREATE INDEX "quote_buyer_id_idx" ON "quote"("buyer_id");

-- CreateIndex
CREATE INDEX "quote_agent_profile_id_idx" ON "quote"("agent_profile_id");

-- CreateIndex
CREATE INDEX "quote_offer_id_idx" ON "quote"("offer_id");

-- CreateIndex
CREATE INDEX "quote_expires_at_idx" ON "quote"("expires_at");

-- CreateIndex
CREATE INDEX "stock_reservation_offer_id_expires_at_idx" ON "stock_reservation"("offer_id", "expires_at");

-- CreateIndex
CREATE INDEX "stock_reservation_quote_id_idx" ON "stock_reservation"("quote_id");

-- CreateIndex
CREATE UNIQUE INDEX "approval_quote_id_key" ON "approval"("quote_id");

-- CreateIndex
CREATE UNIQUE INDEX "customer_order_order_no_key" ON "customer_order"("order_no");

-- CreateIndex
CREATE UNIQUE INDEX "customer_order_quote_id_key" ON "customer_order"("quote_id");

-- CreateIndex
CREATE INDEX "customer_order_buyer_id_idx" ON "customer_order"("buyer_id");

-- CreateIndex
CREATE INDEX "customer_order_merchant_id_idx" ON "customer_order"("merchant_id");

-- CreateIndex
CREATE UNIQUE INDEX "payment_event_provider_event_id_key" ON "payment_event"("provider_event_id");

-- CreateIndex
CREATE INDEX "payment_event_quote_id_idx" ON "payment_event"("quote_id");

-- CreateIndex
CREATE INDEX "payment_event_order_id_idx" ON "payment_event"("order_id");

-- CreateIndex
CREATE INDEX "shipment_order_id_idx" ON "shipment"("order_id");

-- CreateIndex
CREATE INDEX "return_request_order_id_idx" ON "return_request"("order_id");

-- CreateIndex
CREATE UNIQUE INDEX "agent_app_name_key" ON "agent_app"("name");

-- CreateIndex
CREATE INDEX "agent_profile_user_id_idx" ON "agent_profile"("user_id");

-- CreateIndex
CREATE INDEX "agent_call_agent_profile_id_created_at_idx" ON "agent_call"("agent_profile_id", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "agent_spend_quote_id_key" ON "agent_spend"("quote_id");

-- CreateIndex
CREATE INDEX "agent_spend_agent_profile_id_created_at_idx" ON "agent_spend"("agent_profile_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "rfq_rfq_no_key" ON "rfq"("rfq_no");

-- CreateIndex
CREATE INDEX "rfq_organization_id_idx" ON "rfq"("organization_id");

-- CreateIndex
CREATE UNIQUE INDEX "supplier_quote_rfq_id_merchant_id_version_no_key" ON "supplier_quote"("rfq_id", "merchant_id", "version_no");

-- CreateIndex
CREATE UNIQUE INDEX "purchase_order_po_no_key" ON "purchase_order"("po_no");

-- CreateIndex
CREATE UNIQUE INDEX "purchase_order_rfq_id_key" ON "purchase_order"("rfq_id");

-- CreateIndex
CREATE UNIQUE INDEX "purchase_order_supplier_quote_id_key" ON "purchase_order"("supplier_quote_id");

-- CreateIndex
CREATE INDEX "goods_receipt_purchase_order_id_idx" ON "goods_receipt"("purchase_order_id");

-- AddForeignKey
ALTER TABLE "app_user" ADD CONSTRAINT "app_user_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organization"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "audit_event" ADD CONSTRAINT "audit_event_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organization"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "idempotency_key" ADD CONSTRAINT "idempotency_key_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organization"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "merchant" ADD CONSTRAINT "merchant_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organization"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "delivery_rule" ADD CONSTRAINT "delivery_rule_merchant_id_fkey" FOREIGN KEY ("merchant_id") REFERENCES "merchant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "category" ADD CONSTRAINT "category_parent_id_fkey" FOREIGN KEY ("parent_id") REFERENCES "category"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "product" ADD CONSTRAINT "product_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "category"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "product_attribute" ADD CONSTRAINT "product_attribute_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "product"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "variant" ADD CONSTRAINT "variant_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "product"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offer" ADD CONSTRAINT "offer_merchant_id_fkey" FOREIGN KEY ("merchant_id") REFERENCES "merchant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "offer" ADD CONSTRAINT "offer_variant_id_fkey" FOREIGN KEY ("variant_id") REFERENCES "variant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "price_step" ADD CONSTRAINT "price_step_offer_id_fkey" FOREIGN KEY ("offer_id") REFERENCES "offer"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "feed" ADD CONSTRAINT "feed_merchant_id_fkey" FOREIGN KEY ("merchant_id") REFERENCES "merchant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "feed_run" ADD CONSTRAINT "feed_run_feed_id_fkey" FOREIGN KEY ("feed_id") REFERENCES "feed"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "feed_row_error" ADD CONSTRAINT "feed_row_error_feed_run_id_fkey" FOREIGN KEY ("feed_run_id") REFERENCES "feed_run"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "quote" ADD CONSTRAINT "quote_buyer_id_fkey" FOREIGN KEY ("buyer_id") REFERENCES "app_user"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "quote" ADD CONSTRAINT "quote_agent_profile_id_fkey" FOREIGN KEY ("agent_profile_id") REFERENCES "agent_profile"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "quote" ADD CONSTRAINT "quote_offer_id_fkey" FOREIGN KEY ("offer_id") REFERENCES "offer"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "quote" ADD CONSTRAINT "quote_replaces_quote_id_fkey" FOREIGN KEY ("replaces_quote_id") REFERENCES "quote"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "stock_reservation" ADD CONSTRAINT "stock_reservation_offer_id_fkey" FOREIGN KEY ("offer_id") REFERENCES "offer"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "stock_reservation" ADD CONSTRAINT "stock_reservation_quote_id_fkey" FOREIGN KEY ("quote_id") REFERENCES "quote"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approval" ADD CONSTRAINT "approval_quote_id_fkey" FOREIGN KEY ("quote_id") REFERENCES "quote"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "approval" ADD CONSTRAINT "approval_decided_by_id_fkey" FOREIGN KEY ("decided_by_id") REFERENCES "app_user"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "customer_order" ADD CONSTRAINT "customer_order_quote_id_fkey" FOREIGN KEY ("quote_id") REFERENCES "quote"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "customer_order" ADD CONSTRAINT "customer_order_buyer_id_fkey" FOREIGN KEY ("buyer_id") REFERENCES "app_user"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "customer_order" ADD CONSTRAINT "customer_order_merchant_id_fkey" FOREIGN KEY ("merchant_id") REFERENCES "merchant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "payment_event" ADD CONSTRAINT "payment_event_quote_id_fkey" FOREIGN KEY ("quote_id") REFERENCES "quote"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "payment_event" ADD CONSTRAINT "payment_event_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "customer_order"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "shipment" ADD CONSTRAINT "shipment_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "customer_order"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "return_request" ADD CONSTRAINT "return_request_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "customer_order"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_profile" ADD CONSTRAINT "agent_profile_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "app_user"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_profile" ADD CONSTRAINT "agent_profile_agent_app_id_fkey" FOREIGN KEY ("agent_app_id") REFERENCES "agent_app"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_call" ADD CONSTRAINT "agent_call_agent_profile_id_fkey" FOREIGN KEY ("agent_profile_id") REFERENCES "agent_profile"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_spend" ADD CONSTRAINT "agent_spend_agent_profile_id_fkey" FOREIGN KEY ("agent_profile_id") REFERENCES "agent_profile"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "agent_spend" ADD CONSTRAINT "agent_spend_quote_id_fkey" FOREIGN KEY ("quote_id") REFERENCES "quote"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "rfq" ADD CONSTRAINT "rfq_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organization"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "supplier_quote" ADD CONSTRAINT "supplier_quote_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "rfq"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "supplier_quote" ADD CONSTRAINT "supplier_quote_merchant_id_fkey" FOREIGN KEY ("merchant_id") REFERENCES "merchant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "purchase_order" ADD CONSTRAINT "purchase_order_rfq_id_fkey" FOREIGN KEY ("rfq_id") REFERENCES "rfq"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "purchase_order" ADD CONSTRAINT "purchase_order_supplier_quote_id_fkey" FOREIGN KEY ("supplier_quote_id") REFERENCES "supplier_quote"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "purchase_order" ADD CONSTRAINT "purchase_order_requested_by_id_fkey" FOREIGN KEY ("requested_by_id") REFERENCES "app_user"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "purchase_order" ADD CONSTRAINT "purchase_order_approved_by_id_fkey" FOREIGN KEY ("approved_by_id") REFERENCES "app_user"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "goods_receipt" ADD CONSTRAINT "goods_receipt_purchase_order_id_fkey" FOREIGN KEY ("purchase_order_id") REFERENCES "purchase_order"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Written by hand: rules that Prisma's schema can't express.
ALTER TABLE "app_user" ADD CHECK (cardinality("roles") > 0);
ALTER TABLE "merchant" ADD CHECK ("reliability" BETWEEN 0 AND 100);
ALTER TABLE "delivery_rule" ADD CHECK ("days" >= 0 AND "charge_paise" >= 0 AND "pin_from" <= "pin_to");
ALTER TABLE "offer" ADD CHECK ("price_paise" > 0 AND "price_paise" <= "mrp_paise");
ALTER TABLE "offer" ADD CHECK ("stock" >= 0);
ALTER TABLE "offer" ADD CHECK ("moq" >= 1);
ALTER TABLE "price_step" ADD CHECK ("min_quantity" >= 1 AND "price_paise" > 0);
ALTER TABLE "quote" ADD CHECK ("quantity" >= 1 AND "total_paise" > 0);
ALTER TABLE "stock_reservation" ADD CHECK ("quantity" >= 1);
ALTER TABLE "agent_profile" ADD CHECK (cardinality("category_ids") > 0);
ALTER TABLE "agent_profile" ADD CHECK ("per_order_paise" > 0 AND "monthly_paise" >= "per_order_paise");
ALTER TABLE "agent_spend" ADD CHECK ("amount_paise" > 0);
ALTER TABLE "rfq" ADD CHECK ("quantity" >= 1 AND "weight_price" + "weight_speed" + "weight_reliability" = 100);
ALTER TABLE "supplier_quote" ADD CHECK ("unit_price_paise" > 0 AND "freight_paise" >= 0 AND "delivery_days" >= 0);
ALTER TABLE "goods_receipt" ADD CHECK ("accepted" >= 0 AND "rejected" >= 0);

-- One live profile per buyer and agent. Stopped ones stay as history.
CREATE UNIQUE INDEX "agent_profile_one_live" ON "agent_profile" ("user_id", "agent_app_id") WHERE "revoked_at" IS NULL;
