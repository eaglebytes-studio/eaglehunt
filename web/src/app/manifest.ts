import type { MetadataRoute } from "next";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "Eaglehunt",
    short_name: "Eaglehunt",
    description: "One desk for the agents you already run.",
    start_url: "/desk",
    display: "standalone",
    background_color: "#30201E",
    theme_color: "#30201E",
    icons: [
      { src: "/brand/eaglehunt-badge-192.png", sizes: "192x192", type: "image/png" },
      { src: "/brand/eaglehunt-badge-512.png", sizes: "512x512", type: "image/png" },
      { src: "/brand/eaglehunt-badge.svg", sizes: "any", type: "image/svg+xml" },
    ],
  };
}
