import js from "@eslint/js";
import tseslint from "typescript-eslint";

export default [
  js.configs.recommended,
  ...tseslint.configs.recommended,
  {
    ignores: [
      "out/",
      ".next/",
      "node_modules/",
      "src/content/",
      "playwright-report/",
      "test-results/",
      "blob-report/",
    ],
  },
];
