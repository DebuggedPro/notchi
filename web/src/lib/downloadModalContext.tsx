"use client";

import {
  createContext,
  useContext,
  useState,
  useCallback,
  ReactNode,
  useEffect,
} from "react";

interface DownloadModalContextType {
  isOpen: boolean;
  openModal: () => void;
  closeModal: () => void;
  triggerDownload: (downloadUrl: string) => void;
}

const DownloadModalContext = createContext<DownloadModalContextType | null>(null);

export const MACOS_DOWNLOAD_URL = "/downloads/Notchi.dmg";

export function DownloadModalProvider({ children }: { children: ReactNode }) {
  const [isOpen, setIsOpen] = useState(false);

  const openModal = useCallback(() => {
    setIsOpen(true);
  }, []);

  const closeModal = useCallback(() => {
    setIsOpen(false);
  }, []);

  const triggerDownload = useCallback((downloadUrl: string) => {
    const link = document.createElement("a");
    link.href = downloadUrl;
    link.download = "";
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);

    setIsOpen(true);
  }, []);

  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape" && isOpen) {
        closeModal();
      }
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [isOpen, closeModal]);

  return (
    <DownloadModalContext.Provider
      value={{ isOpen, openModal, closeModal, triggerDownload }}
    >
      {children}
    </DownloadModalContext.Provider>
  );
}

export function useDownloadModal() {
  const context = useContext(DownloadModalContext);
  if (!context) {
    throw new Error(
      "useDownloadModal must be used within a DownloadModalProvider"
    );
  }
  return context;
}
