import type { Timestamp } from "firebase/firestore";

/**
 * FitCheck Marketplace Firestore contracts.
 * Prices are stored as whole NGN units and converted to kobo only by Cloud Functions.
 */
export type UserRole = "customer" | "tailor" | "supplier";
export type OutfitCategory = "Ankara" | "Lace" | "Asoebi" | "Agbada" | "Corporate";
export type AssetCategory = "Fabrics" | "Sewing Machines" | "Threads & Needles" | "Mannequins" | "Accessories";
export type MarketplaceItemType = "outfit" | "asset";
export type OrderPaymentStatus =
  | "pending" | "paid" | "failed" | "expired" | "refund_initiating" | "refund_pending"
  | "payment_review" | "in_progress" | "delivered" | "cancelled" | "refunded";
export type MarketplaceOrderStatus =
  | "awaiting_payment" | "deposit_paid" | "paid" | "in_progress"
  | "delivered" | "payment_failed" | "checkout_expired" | "cancelled";

export interface BodyMeasurementValues {
  height?: number;
  bust?: number;
  waist?: number;
  hips?: number;
  shoulder?: number;
  armLength?: number;
  sleeveLength?: number;
  neck?: number;
  bicep?: number;
  wrist?: number;
  thigh?: number;
  inseam?: number;
  outseam?: number;
  dressLength?: number;
}

export interface PrivateMeasurementProfile {
  userId: string;
  values: BodyMeasurementValues;
  unit: "cm";
  displayUnit: "cm" | "in";
  heightCm?: number;
  updatedAt: Timestamp;
}

export interface SharedMeasurementSnapshot {
  unit: "cm";
  values: BodyMeasurementValues;
  sharedAt: Timestamp;
}

export interface UserDocument {
  uid: string;
  role: UserRole;
  fullName: string;
  email?: string;
  phoneNumber?: string;
  photoUrl?: string;
  avatarUrl?: string;
  /** Canonical measurement record: users/{uid}/measurements/profile. */
  bodyMeasurements?: PrivateMeasurementProfile;
  /** Admin-managed only. Never client writable. */
  paystackSubaccountCode?: string;
  isVerifiedVendor?: boolean;
  supplierApplicationStatus?: "pending" | "approved" | "rejected";
  createdAt: Timestamp;
  updatedAt: Timestamp;
}

export interface OutfitDocument {
  tailorId: string;
  title: string;
  description?: string;
  category: OutfitCategory;
  priceNGN: number;
  productionDays: number;
  garmentImageUrl: string;
  vendorName: string;
  vendorRating: number;
  isActive: boolean;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}

export interface TailoringAssetDocument {
  supplierId: string;
  title: string;
  description?: string;
  category: AssetCategory;
  priceNGN: number;
  stockCount: number;
  imageUrl: string;
  vendorName: string;
  vendorRating: number;
  isActive: boolean;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}

export interface MarketplaceOrderDocument {
  buyerId: string;
  sellerId: string;
  itemType: MarketplaceItemType;
  itemId: string;
  itemTitle: string;
  quantity: number;
  /** Present only when the buyer explicitly consents to sharing measurements. */
  customMeasurements?: SharedMeasurementSnapshot;
  measurementShareConsent: boolean;
  depositAmountNGN: number;
  totalAmountNGN: number;
  paymentStatus: OrderPaymentStatus;
  orderStatus: MarketplaceOrderStatus;
  inventoryReserved: boolean;
  expiresAt: Timestamp;
  paystackReference?: string;
  paystackAuthorizationUrl?: string;
  paymentInitializationStatus?: "initialized";
  refundStatus?: "requested" | "manual_review";
  refundReference?: string;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
