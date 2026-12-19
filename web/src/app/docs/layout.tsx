import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Documentation",
  description: "Quick-start guide and troubleshooting for Notchi. Learn how to install, configure, and use Notchi on your Mac.",
};

export default function DocsLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return children;
}
