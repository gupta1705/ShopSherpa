import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "ShopSherpa",
  description: "Find, compare and buy with clear consent",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
