const fs = require('fs');

const [,, inputPath, outputPath] = process.argv;
if (!inputPath || !outputPath) {
  console.error('Usage: node ua-arch-analyze.js <input.json> <output.json>');
  process.exit(1);
}

const input = JSON.parse(fs.readFileSync(inputPath, 'utf8'));
const { fileNodes, importEdges, allEdges } = input;

// Build node map
const nodeMap = {};
for (const n of fileNodes) nodeMap[n.id] = n;

// 1. Group by directory
function dirOf(fp) {
  const parts = fp.split('/');
  return parts.length > 1 ? parts.slice(0, -1).join('/') : '/';
}

const byDirectory = {};
for (const n of fileNodes) {
  const d = dirOf(n.filePath);
  if (!byDirectory[d]) byDirectory[d] = [];
  byDirectory[d].push(n.id);
}

// 2. Group by node type
const byType = {};
for (const n of fileNodes) {
  if (!byType[n.type]) byType[n.type] = [];
  byType[n.type].push(n.id);
}

// 3. Analyze dependency directions
// Build adjacency: for each node, count outgoing (sources) and incoming (targets) edges
const outgoing = {};
const incoming = {};
for (const n of fileNodes) {
  outgoing[n.id] = 0;
  incoming[n.id] = 0;
}
for (const e of allEdges) {
  if (outgoing[e.source] !== undefined) outgoing[e.source]++;
  if (incoming[e.target] !== undefined) incoming[e.target]++;
}

// dependency stat: node -> (out, in)
const depStats = {};
for (const n of fileNodes) {
  depStats[n.id] = { outgoing: outgoing[n.id], incoming: incoming[n.id] };
}

// 4. Identify pattern matches
// Patterns: tag groups, file extension groups, config vs source vs doc
function extension(fp) {
  const i = fp.lastIndexOf('.');
  return i >= 0 ? fp.slice(i) : '';
}
const byExt = {};
for (const n of fileNodes) {
  const ext = extension(n.filePath);
  if (!byExt[ext]) byExt[ext] = [];
  byExt[ext].push(n.id);
}

// Tag frequency
const tagFreq = {};
for (const n of fileNodes) {
  for (const t of (n.tags || [])) {
    tagFreq[t] = (tagFreq[t] || 0) + 1;
  }
}

// 5. Compute fileStats
const fileStats = {
  totalNodes: fileNodes.length,
  totalEdges: allEdges.length,
  totalImportEdges: importEdges.length,
  directoryCount: Object.keys(byDirectory).length,
  typeCounts: Object.fromEntries(Object.entries(byType).map(([k, v]) => [k, v.length])),
  extCounts: Object.fromEntries(Object.entries(byExt).map(([k, v]) => [k, v.length])),
  tagFrequency: tagFreq,
  edgeTypes: Object.fromEntries(
    Object.entries(
      allEdges.reduce((acc, e) => { acc[e.type] = (acc[e.type] || 0) + 1; return acc; }, {})
    )
  ),
};

const result = {
  byDirectory,
  byType,
  depStats,
  byExt,
  tagFrequency: tagFreq,
  fileStats,
};

fs.writeFileSync(outputPath, JSON.stringify(result, null, 2));
console.log(`Wrote analysis to ${outputPath}`);
