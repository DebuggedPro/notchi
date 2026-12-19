"use client";

import { Header } from "@/components/Header";
import { Hero } from "@/components/Hero";
import { WordRevealSection } from "@/components/WordRevealSection";
import { Features } from "@/components/Features";
import { Download } from "@/components/Download";
import { Waitlist } from "@/components/Waitlist";
import { FAQ } from "@/components/FAQ";
import { Footer } from "@/components/Footer";
import { Dock } from "@/components/Dock";

export default function Home() {
  return (
    <main className="min-h-screen">
      <Header />
      <Hero />
      <WordRevealSection />
      <Features />
      <Download />
      <Waitlist />
      <FAQ />
      <Footer />
      <Dock />
    </main>
  );
}
