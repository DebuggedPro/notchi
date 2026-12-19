"use client";

import { ReactNode } from "react";
import { motion } from "framer-motion";

interface FeatureSectionProps {
  number: string;
  title: string;
  description: string;
  children?: ReactNode;
  badge?: string;
  reverse?: boolean;
}

export default function FeatureSection({
  number,
  title,
  description,
  children,
  badge,
  reverse = false,
}: FeatureSectionProps) {
  return (
    <motion.div
      className={`flex flex-col ${reverse ? "lg:flex-row-reverse" : "lg:flex-row"} items-center gap-8 lg:gap-16`}
      initial={{ opacity: 0, y: 40 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-100px" }}
      transition={{ duration: 0.6, ease: "easeOut" }}
    >
      {/* Content */}
      <div className="flex-1 max-w-lg">
        <div className="flex items-center gap-3 mb-4">
          <span className="feature-number">{number}</span>
          {badge && <span className="badge badge-new">{badge}</span>}
        </div>
        <h3 className="text-display text-2xl md:text-3xl text-[var(--color-text-primary)] mb-4">
          {title}
        </h3>
        <p className="text-body text-[var(--color-text-secondary)]">
          {description}
        </p>
      </div>

      {/* Visual */}
      <div className="flex-1 w-full max-w-md">
        {children}
      </div>
    </motion.div>
  );
}

export function FeatureGrid({ children }: { children: ReactNode }) {
  return (
    <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
      {children}
    </div>
  );
}

interface FeatureCardProps {
  icon: string;
  title: string;
  description: string;
}

export function FeatureCard({ icon, title, description }: FeatureCardProps) {
  return (
    <motion.div
      className="card p-6"
      initial={{ opacity: 0, y: 20 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-50px" }}
      transition={{ duration: 0.5 }}
    >
      <span className="text-2xl mb-3 block">{icon}</span>
      <h4 className="text-[var(--color-text-primary)] font-semibold mb-2">
        {title}
      </h4>
      <p className="text-[var(--color-text-secondary)] text-sm">
        {description}
      </p>
    </motion.div>
  );
}
