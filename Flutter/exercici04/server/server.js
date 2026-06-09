const express = require('express');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = 3000;

app.use(express.json());

// POST /items
// Body:{ "category": "characters" | "locations" | "enemies" }
// Retorna array JSON amb els items de la categoria demanada
app.post('/items', (req, res) => {
  const { category } = req.body;

  if (!category) {
    return res.status(400).json({ error: 'Missing "category" field in request body.' });
  }

  const safeName = category.toLowerCase().replace(/[^a-z]/g, '');
  const filePath = path.join(__dirname, 'data', `${safeName}.json`);

  if (!fs.existsSync(filePath)) {
    return res.status(404).json({ error: `Category "${category}" not found.` });
  }

  try {
    const raw = fs.readFileSync(filePath, 'utf-8');
    const items = JSON.parse(raw);
    res.json(items);
  } catch (err) {
    console.error('Error reading JSON:', err);
    res.status(500).json({ error: 'Internal server error.' });
  }
});

// GET /images/:category/:filename
// Retorna l'arxiu d'imatge per a la categoria i el nom de fitxer donats
app.get('/images/:category/:filename', (req, res) => {
  const { category, filename } = req.params;

  const safeCategory = category.toLowerCase().replace(/[^a-z]/g, '');
  const safeFilename = path.basename(filename); // prevents path traversal

  const imagePath = path.join(__dirname, 'data', 'images', safeCategory, safeFilename);

  if (!fs.existsSync(imagePath)) {
    return res.status(404).json({ error: 'Image not found.' });
  }

  res.sendFile(imagePath);
});

// Iniciar servidor
app.listen(PORT, () => {
  console.log(`Deltarune DB server running at http://localhost:${PORT}`);
  console.log('');
  console.log('Endpoints:');
  console.log(`  POST http://localhost:${PORT}/items`);
  console.log(`    body: { "category": "characters" }`)
  console.log(`  GET  http://localhost:${PORT}/images/:category/:filename`);
});