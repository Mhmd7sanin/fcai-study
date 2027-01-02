import { buildExamCompanions } from "./build-exam-companions";

buildExamCompanions().catch((error) => {
  console.error(error instanceof Error ? error.stack ?? error.message : String(error));
  process.exitCode = 1;
});
