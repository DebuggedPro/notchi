"use client";

import { useRef } from "react";
import { motion, useScroll, useTransform } from "framer-motion";

const STATEMENT = `Notchi transforms your MacBook notch from a camera cutout into a powerful command center. Quick timers, now playing, battery status, and corner gestures — all without leaving your flow.`;

function Word({
  word,
  index,
  total,
  scrollYProgress,
}: {
  word: string;
  index: number;
  total: number;
  scrollYProgress: ReturnType<typeof useScroll>["scrollYProgress"];
}) {
  const start = index / total;
  const end = (index + 1) / total;

  const opacity = useTransform(scrollYProgress, [start, end], [0.15, 1]);

  return (
    <motion.span style={{ opacity }} className="inline">
      {word}{" "}
    </motion.span>
  );
}

export function WordRevealSection() {
  const sectionRef = useRef<HTMLDivElement>(null);

  const { scrollYProgress } = useScroll({
    target: sectionRef,
    offset: ["start 85%", "end 50%"],
  });

  const words = STATEMENT.split(" ");

  return (
    <section
      ref={sectionRef}
      className="relative py-32 sm:py-40 px-4 sm:px-6"
    >
      <div className="max-w-4xl mx-auto">
        <p className="text-2xl sm:text-3xl lg:text-4xl font-semibold leading-relaxed text-ink tracking-tight">
          {words.map((word, index) => (
            <Word
              key={`${word}-${index}`}
              word={word}
              index={index}
              total={words.length}
              scrollYProgress={scrollYProgress}
            />
          ))}
        </p>
      </div>
    </section>
  );
}
