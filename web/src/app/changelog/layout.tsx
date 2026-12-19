import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Changelog",
  description: "New features, improvements, and fixes in each version of Notchi.",
};

export default function ChangelogLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return children;
}
