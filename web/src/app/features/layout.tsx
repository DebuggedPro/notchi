import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Features",
  description: "All features of Notchi: notch dashboard, corner gestures, Notchi Portal file transfer, media player, equalizer, lock screen, and more.",
};

export default function FeaturesLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return children;
}
