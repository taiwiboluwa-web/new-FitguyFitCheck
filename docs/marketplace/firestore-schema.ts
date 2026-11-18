/**
 * FitCheck Marketplace Firestore document contracts.
 * Store money as whole NGN units; convert to kobo only on the trusted server.
 */
export type UserRole = "customer" | "tailor" | "supplier";
export type OutfitCategory = "Ankara" | "Lace" | "Asoebi" | "Agbada" | "Corporate";
export type AssetCategory = "Fabrics" | "Sewing Machines" | "Threads & Needles" | "Mannequins" | "Accessories";
export type MarketplaceItemType = "outfit" | "asset";
export type OrderPaymentStatus = "pending" | "paid" | "in_progress" | "delivered" | "cancelled" | "refunded";

export interface BodyMeasurements {
  unit: "cm";
  height?: number; bust?: number; waist?: number; hips?: number;
  shoulder?: number; armLength?: number; sleeveLength?: number;
  neck?: number; upperArm?: number; wrist?: number; thigh?: number;
  inseam?: number; outseam?: number; garmentLength?: number;
  updatedAt: FirebaseFirestore.Timestamp;
}

export interface UserDocument {
  uid: string;
  role: UserRole;
  fullName: string;
  email?: string;
  phoneNumber?: string;
  photoUrl?: string;
  avatarUrl?: string;
  bodyMeasurements?: BodyMeasurements;
  /** Server/admin managed only; never writable by a client. */
  paystackSubaccountCode?: string;
  isVerifiedVendor?: boolean;
  createdAt: FirebaseFirestore.Timestamp;
  updatedAt: FirebaseFirestore.Timestamp;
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
  createdAt: FirebaseFirestore.Timestamp;
  updatedAt: FirebaseFirestore.Timestamp;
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
  createdAt: FirebaseFirestore.Timestamp;
  updatedAt: FirebaseFirestore.Timestamp;
}

export interface MarketplaceOrderDocument {
  buyerId: string;
  sellerId: string;
  itemType: MarketplaceItemType;
  itemId: string;
  itemTitle: string;
  quantity: number;
  /** Copy only when the buyer explicitly consents to sharing measurements. */
  customMeasurements?: BodyMeasurements;
  depositAmountNGN: number;
  totalAmountNGN: number;
  paymentStatus: OrderPaymentStatus;
  paystackReference?: string;
  createdAt: FirebaseFirestore.Timestamp;
  updatedAt: FirebaseFirestore.Timestamp;
}
