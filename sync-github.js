const fs = require("fs");
const path = require("path");
const { execSync } = require("child_process");

const root = __dirname;
const owner = "ttins-gif";
const repo = "StudyLock-iOS";
const branch = "main";

const IGNORE = new Set([".git", ".github", "node_modules", "build", ".DS_Store"]);

function walk(dir) {
  let results = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (IGNORE.has(entry.name)) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) results = results.concat(walk(full));
    else results.push(full);
  }
  return results;
}

function getExistingSha(relPath) {
  try {
    const out = execSync(`gh api repos/${owner}/${repo}/contents/${relPath}?ref=${branch}`, {
      stdio: ["ignore", "pipe", "ignore"]
    }).toString();
    return JSON.parse(out).sha || null;
  } catch {
    return null;
  }
}

const files = walk(root);
console.log(`Syncing ${files.length} files to https://github.com/${owner}/${repo} ...`);

for (const file of files) {
  const rel = path.relative(root, file).replace(/\\/g, "/");
  const contentB64 = fs.readFileSync(file).toString("base64");
  const sha = getExistingSha(rel);
  const body = {
    message: sha ? `Update ${rel}` : `Add ${rel}`,
    content: contentB64,
    branch
  };
  if (sha) body.sha = sha;

  execSync(`gh api -X PUT repos/${owner}/${repo}/contents/${rel} --input -`, {
    input: JSON.stringify(body),
    stdio: ["pipe", "ignore", "pipe"]
  });
  console.log(`${sha ? "Updated" : "Added"}: ${rel}`);
}

console.log("All files synced to GitHub successfully!");
