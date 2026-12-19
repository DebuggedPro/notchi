import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "How it works",
  description: "Get started with Notchi in four simple steps: install, grant permissions, pair your iPhone, and customize your notch.",
};

export default function HowItWorksLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return children;
}
