// PROTOTYPE - NOT FOR PRODUCTION
// Manifesto da arte: folhas de sprite pixel art animadas (2 quadros de animação por linha; o 3o quadro é a silhueta branca).
// Para trocar a arte, aponte 'src' para outra folha e ajuste fw/fh e anims {row, frames, fps, loop}.
window.SPRITES = {
 "soldier": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 0,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 0,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 0,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 0,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "runner": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 1,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 1,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 1,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 1,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "shieldbearer": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 2,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 2,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 2,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 2,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "rogue": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 3,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 3,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 3,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 3,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "healer": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 4,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 4,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 4,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 4,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "goblin": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 5,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 5,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 5,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 5,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "orc": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 6,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 6,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 6,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 6,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "skeleton": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 7,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 7,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 7,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 7,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "warlord": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 8,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 8,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 8,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 8,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "slime": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 9,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 9,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 9,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 9,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "bat": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 10,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 10,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 10,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 10,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "ram": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 11,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 11,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 11,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 11,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "wolf": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 12,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 12,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 12,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 12,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "dragon": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 13,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 13,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 13,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 13,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "knight": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 14,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 14,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 14,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 14,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "archer": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 15,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 15,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 15,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 15,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "mage": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 16,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 16,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 16,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 16,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "peasant": {
  "src": "assets/pixel/characters.png",
  "fw": 16,
  "fh": 16,
  "pixel": true,
  "h": 104,
  "anims": {
   "idle": {
    "row": 17,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 17,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 17,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 17,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "warden": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 0,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 0,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 0,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 0,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "ghost": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 1,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 1,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 1,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 1,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "zombie": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 2,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 2,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 2,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 2,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "cultist": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 3,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 3,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 3,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 3,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "imp": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 4,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 4,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 4,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 4,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "spider": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 5,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 5,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 5,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 5,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "eye": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 6,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 6,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 6,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 6,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "wisp": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 7,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 7,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 7,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 7,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "shroom": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 8,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 8,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 8,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 8,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "gargoyle": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 9,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 9,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 9,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 9,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "colossus": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 10,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 10,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 10,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 10,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "lich": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 11,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 11,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 11,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 11,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "wyrm": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 150,
  "anims": {
   "idle": {
    "row": 12,
    "frames": 2,
    "fps": 2.5
   },
   "walk": {
    "row": 12,
    "frames": 2,
    "fps": 7
   },
   "attack": {
    "row": 12,
    "frames": 2,
    "fps": 11
   },
   "cast": {
    "row": 12,
    "frames": 2,
    "fps": 9
   }
  }
 },
 "grave": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 110,
  "anims": {
   "idle": {
    "row": 50,
    "frames": 2,
    "fps": 3
   }
  }
 },
 "brazier": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 110,
  "anims": {
   "idle": {
    "row": 51,
    "frames": 2,
    "fps": 3
   }
  }
 },
 "pillar": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 110,
  "anims": {
   "idle": {
    "row": 55,
    "frames": 1,
    "fps": 3
   }
  }
 },
 "crystal": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 110,
  "anims": {
   "idle": {
    "row": 53,
    "frames": 1,
    "fps": 3
   }
  }
 },
 "dead_tree": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 110,
  "anims": {
   "idle": {
    "row": 54,
    "frames": 1,
    "fps": 3
   }
  }
 },
 "skulls": {
  "src": "assets/pixel/monsters.png",
  "fw": 32,
  "fh": 32,
  "pixel": true,
  "h": 110,
  "anims": {
   "idle": {
    "row": 52,
    "frames": 1,
    "fps": 3
   }
  }
 }
};
