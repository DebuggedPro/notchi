"use client";

import { createContext, useContext, useState, useCallback, ReactNode } from "react";

export type MascotReaction = "wave" | "jump" | "spin" | "nod" | "celebrate" | "idle";

interface MascotContextType {
  reaction: MascotReaction;
  triggerMascot: (reaction: MascotReaction) => void;
  speechBubble: string | null;
  setSpeechBubble: (text: string | null) => void;
}

const MascotContext = createContext<MascotContextType | null>(null);

const SPEECH_BUBBLES: Record<MascotReaction, string[]> = {
  wave: ["Hey there!", "Welcome!", "Hi friend!", "Hello! 👋"],
  jump: ["Woohoo!", "Let's go!", "Exciting!", "Yes!"],
  spin: ["Wheee!", "So fun!", "Corner power!", "Swoosh!"],
  nod: ["Got it!", "Yep yep!", "Makes sense!", "Mm-hmm!"],
  celebrate: ["Woohoo! 🎉", "100% Free!", "Open Source!", "Amazing!"],
  idle: [],
};

export function MascotProvider({ children }: { children: ReactNode }) {
  const [reaction, setReaction] = useState<MascotReaction>("idle");
  const [speechBubble, setSpeechBubble] = useState<string | null>(null);

  const triggerMascot = useCallback((newReaction: MascotReaction) => {
    if (newReaction === "idle") {
      setReaction("idle");
      setSpeechBubble(null);
      return;
    }

    setReaction(newReaction);
    
    const bubbles = SPEECH_BUBBLES[newReaction];
    if (bubbles.length > 0) {
      const randomBubble = bubbles[Math.floor(Math.random() * bubbles.length)];
      setSpeechBubble(randomBubble);
    }

    setTimeout(() => {
      setReaction("idle");
      setSpeechBubble(null);
    }, 2000);
  }, []);

  return (
    <MascotContext.Provider value={{ reaction, triggerMascot, speechBubble, setSpeechBubble }}>
      {children}
    </MascotContext.Provider>
  );
}

export function useMascot() {
  const context = useContext(MascotContext);
  if (!context) {
    throw new Error("useMascot must be used within a MascotProvider");
  }
  return context;
}

export function triggerMascotEvent(reaction: MascotReaction) {
  if (typeof window !== "undefined") {
    window.dispatchEvent(new CustomEvent("mascot-trigger", { detail: { reaction } }));
  }
}
