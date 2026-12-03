const WebSocket = require('ws');
const http = require('http');

const PORT = process.env.PORT || 8080;
const MAP_WIDTH = 1280;
const MAP_HEIGHT = 720;
const TICK_RATE = 30; // 30 FPS
const TICK_INTERVAL = 1000 / TICK_RATE;

const OBSTACLES = [
  { x: 640, y: 180, width: 750, height: 60 },
  { x: 640, y: 540, width: 750, height: 60 }
];

function isInsideObstacle(x, y, radius = 20) {
  for (const obs of OBSTACLES) {
    const minX = obs.x - obs.width / 2;
    const maxX = obs.x + obs.width / 2;
    const minY = obs.y - obs.height / 2;
    const maxY = obs.y + obs.height / 2;

    const closestX = Math.max(minX, Math.min(x, maxX));
    const closestY = Math.max(minY, Math.min(y, maxY));

    const distSq = (x - closestX) ** 2 + (y - closestY) ** 2;
    if (distSq < radius ** 2) {
      return true;
    }
  }
  return false;
}

function getRandomSpawnPoint() {
  const maxAttempts = 100;
  for (let i = 0; i < maxAttempts; i++) {
    const x = 50 + Math.random() * (MAP_WIDTH - 100);
    const y = 50 + Math.random() * (MAP_HEIGHT - 100);
    if (!isInsideObstacle(x, y, 30)) {
      return { x, y };
    }
  }
  const fallbacks = [
    { x: 100, y: 100 },
    { x: 1180, y: 100 },
    { x: 100, y: 620 },
    { x: 1180, y: 620 },
    { x: 640, y: 360 }
  ];
  return fallbacks[Math.floor(Math.random() * fallbacks.length)];
}

const server = http.createServer((req, res) => {
  res.writeHead(200, { 'Content-Type': 'text/plain' });
  res.end('Battle Royale WebSocket Server is running.\n');
});

const wss = new WebSocket.Server({ server });

let gameState = 'waiting';
const clients = new Map();
let bullets = [];
let pickups = [];
let bulletIdCounter = 0;
let pickupIdCounter = 0;
let resetTimer = null;

const MAX_PLAYERS = 2; // 2 for testing
const MAX_PICKUPS = 6;
const PICKUP_SPAWN_INTERVAL = 10000;
let lastPickupSpawnTime = Date.now();

function broadcast(message) {
  const payload = JSON.stringify(message);
  for (const client of clients.keys()) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(payload);
    }
  }
}

function spawnHealthPickup() {
  if (pickups.length >= MAX_PICKUPS) return;

  // Try to find a free spot
  for (let attempt = 0; attempt < 50; attempt++) {
    const x = 40 + Math.random() * (MAP_WIDTH - 80);
    const y = 40 + Math.random() * (MAP_HEIGHT - 80);

    if (!isInsideObstacle(x, y, 12)) {
      const pickup = {
        id: `pickup_${pickupIdCounter++}`,
        x,
        y
      };
      pickups.push(pickup);
      console.log(`Spawned health pickup at (${x.toFixed(1)}, ${y.toFixed(1)})`);
      break;
    }
  }
}

function resetGame() {
  console.log("Resetting game lobby...");
  bullets = [];
  pickups = [];
  gameState = 'waiting';
  resetTimer = null;

  // Re-verify current clients. Keep only those that are still connected.
  // Any remaining clients are reset to starting parameters
  for (const [ws, player] of clients.entries()) {
    if (ws.readyState !== WebSocket.OPEN) {
      clients.delete(ws);
    } else {
      player.health = 100;
      player.alive = true;
      player.x = 0;
      player.y = 0;
      player.angle = 0;
    }
  }

  // Notify clients
  sendLobbyUpdate();
  checkGameStart();
}

function sendLobbyUpdate() {
  const connectedCount = clients.size;
  broadcast({
    type: 'waiting',
    connectedCount,
    requiredCount: MAX_PLAYERS
  });
}

function checkGameStart() {
  if (gameState === 'waiting' && clients.size >= MAX_PLAYERS) {
    console.log("5 players connected! Starting round...");
    gameState = 'playing';
    bullets = [];
    pickups = [];

    // Position players at random spawn points
    for (const player of clients.values()) {
      const spawn = getRandomSpawnPoint();
      player.x = spawn.x;
      player.y = spawn.y;
      player.health = 100;
      player.alive = true;
      player.angle = 0;
    }

    // Spawn initial pickups
    for (let i = 0; i < 3; i++) {
      spawnHealthPickup();
    }

    // Send start signal to each client, telling them their own ID and initial state
    for (const [ws, player] of clients.entries()) {
      const playersList = {};
      for (const p of clients.values()) {
        playersList[p.id] = {
          id: p.id,
          name: p.name,
          x: p.x,
          y: p.y,
          angle: p.angle,
          health: p.health,
          alive: p.alive
        };
      }

      ws.send(JSON.stringify({
        type: 'start',
        playerId: player.id,
        players: playersList,
        pickups: pickups
      }));
    }
  }
}

wss.on('connection', (ws) => {
  const playerId = `player_${Math.random().toString(36).substring(2, 9)}`;
  const defaultPlayer = {
    id: playerId,
    name: `Player_${playerId.substring(7)}`,
    x: 0,
    y: 0,
    angle: 0,
    health: 100,
    alive: true
  };

  clients.set(ws, defaultPlayer);
  console.log(`Client connected: ${playerId}. Total: ${clients.size}`);

  if (gameState === 'playing' || gameState === 'ended') {
    // If the game is already in progress, they connect as a spectator
    defaultPlayer.alive = false;
    defaultPlayer.health = 0;
    // Send them standard info
    const playersList = {};
    for (const p of clients.values()) {
      playersList[p.id] = {
        id: p.id,
        name: p.name,
        x: p.x,
        y: p.y,
        angle: p.angle,
        health: p.health,
        alive: p.alive
      };
    }
    ws.send(JSON.stringify({
      type: 'spectator_start',
      playerId,
      players: playersList,
      pickups: pickups,
      gameState
    }));
  } else {
    // Game is waiting
    sendLobbyUpdate();
    checkGameStart();
  }

  // Handle messages
  ws.on('message', (message) => {
    try {
      const data = JSON.parse(message);
      const player = clients.get(ws);
      if (!player) return;

      switch (data.type) {
        case 'join':
          if (data.name) {
            player.name = data.name.trim();
          }
          console.log(`${player.id} changed name to: ${player.name}`);
          if (gameState === 'waiting') {
            sendLobbyUpdate();
          }
          break;

        case 'move':
          if (gameState === 'playing' && player.alive) {
            // Update position (validation: clamp within bounds)
            player.x = Math.max(20, Math.min(MAP_WIDTH - 20, data.x));
            player.y = Math.max(20, Math.min(MAP_HEIGHT - 20, data.y));
            player.angle = data.angle || 0;
          }
          break;

        case 'shoot':
          if (gameState === 'playing' && player.alive) {
            const startX = data.x;
            const startY = data.y;
            const dirX = data.dirX;
            const dirY = data.dirY;

            // Spawn bullet
            const bullet = {
              id: `bullet_${bulletIdCounter++}`,
              ownerId: player.id,
              x: startX,
              y: startY,
              vx: dirX * 500, // 500 px/s speed
              vy: dirY * 500
            };
            bullets.push(bullet);
          }
          break;

        case 'restart':
          // Re-queue player if round is over
          if (gameState === 'ended') {
            // If they are still connected, they will be reset in resetGame.
            // But we can trigger immediate reset if resetTimer is not active.
            // (Typically resetTimer resets it automatically after 5s)
          }
          break;
      }
    } catch (e) {
      console.error('Error handling message:', e);
    }
  });

  // Handle disconnect
  ws.on('close', () => {
    const player = clients.get(ws);
    if (player) {
      console.log(`Client disconnected: ${player.id}`);
      clients.delete(ws);

      if (gameState === 'playing') {
        // Mark as dead so game can end correctly
        player.alive = false;
        player.health = 0;
        broadcast({
          type: 'disconnected',
          playerId: player.id
        });
        checkVictoryCondition();
      } else if (gameState === 'waiting') {
        sendLobbyUpdate();
      }
    }
  });
});

function checkVictoryCondition() {
  if (gameState !== 'playing') return;
  const activePlayers = Array.from(clients.values()).filter(p => p.health > 0 && p.alive);

  if (activePlayers.length <= 1) {
    gameState = 'ended';
    const winner = activePlayers[0] || null;

    console.log(`Round ended! Winner: ${winner ? winner.name : 'None (Everyone Died)'}`);

    broadcast({
      type: 'victory',
      winnerId: winner ? winner.id : null,
      winnerName: winner ? winner.name : 'No one'
    });

    if (resetTimer) clearTimeout(resetTimer);
    resetTimer = setTimeout(resetGame, 5000);
  }
}

setInterval(() => {
  if (gameState !== 'playing') return;

  const now = Date.now();
  const dt = TICK_INTERVAL / 1000;

  if (now - lastPickupSpawnTime >= PICKUP_SPAWN_INTERVAL) {
    lastPickupSpawnTime = now;
    if (pickups.length < MAX_PICKUPS) {
      spawnHealthPickup();
    }
  }

  const activeBullets = [];
  for (const bullet of bullets) {
    bullet.x += bullet.vx * dt;
    bullet.y += bullet.vy * dt;

    let destroyed = false;

    if (bullet.x < -10 || bullet.x > MAP_WIDTH + 10 || bullet.y < -10 || bullet.y > MAP_HEIGHT + 10) {
      destroyed = true;
    }
    if (!destroyed && isInsideObstacle(bullet.x, bullet.y, 4)) {
      destroyed = true;
    }

    if (!destroyed) {
      for (const player of clients.values()) {
        if (player.alive && player.id !== bullet.ownerId) {
          const distSq = (bullet.x - player.x) ** 2 + (bullet.y - player.y) ** 2;
          const collisionDist = 20 + 4;

          if (distSq < collisionDist ** 2) {
            player.health = Math.max(0, player.health - 20);
            destroyed = true;
            console.log(`Player ${player.id} hit by ${bullet.ownerId}. Health: ${player.health}`);

            if (player.health <= 0) {
              player.alive = false;
              console.log(`Player ${player.id} is eliminated!`);
              broadcast({
                type: 'eliminated',
                playerId: player.id,
                killerId: bullet.ownerId
              });
            }
            break;
          }
        }
      }
    }

    if (!destroyed) {
      activeBullets.push(bullet);
    }
  }
  bullets = activeBullets;

  const activePickups = [];
  for (const pickup of pickups) {
    let collected = false;
    for (const player of clients.values()) {
      if (player.alive && player.health < 100) {
        const distSq = (player.x - pickup.x) ** 2 + (player.y - pickup.y) ** 2;
        const collectionDist = 20 + 12;

        if (distSq < collectionDist ** 2) {
          player.health = Math.min(100, player.health + 30);
          collected = true;
          console.log(`Player ${player.id} collected health pickup! Health: ${player.health}`);
          break;
        }
      }
    }
    if (!collected) {
      activePickups.push(pickup);
    }
  }
  pickups = activePickups;

  checkVictoryCondition();

  const playersState = {};
  for (const p of clients.values()) {
    playersState[p.id] = {
      x: p.x,
      y: p.y,
      angle: p.angle,
      health: p.health,
      alive: p.alive
    };
  }

  broadcast({
    type: 'tick',
    players: playersState,
    bullets: bullets.map(b => ({ id: b.id, x: b.x, y: b.y, vx: b.vx, vy: b.vy })),
    pickups: pickups
  });
}, TICK_INTERVAL);

server.listen(PORT, () => {
  console.log(`Server listening on port ${PORT}`);
  console.log(`WebSocket Server initialized. Listening for client connections at ws://localhost:${PORT}`);
});
