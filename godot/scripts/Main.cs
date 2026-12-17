using Godot;

public partial class Main : Node2D
{
	private const float ArenaWidth = 1080;
	private const float ArenaHeight = 720;
	private GameState _state = GameState.Playing;
	private Node2D _coinsContainer = null!;
	private Node2D _pickupsContainer = null!;

	public override void _Ready()
	{
		AddToGroup("game");
		GameFlow.State = _state;

		CreateWallTileMap();
		CreateWallsAndProps();
		CreateEnemies();
		CreateHazards();
		CreatePickups();
		CreateMovableCrate();
		AddChild(GD.Load<PackedScene>("res://scenes/bullet_pool.tscn").Instantiate());

		var playerScene = GD.Load<PackedScene>("res://scenes/player.tscn");
		var player = playerScene.Instantiate<Player>();
		player.Position = new Vector2(128, 126);
		AddChild(player);

		AddChild(GD.Load<PackedScene>("res://scenes/UI.tscn").Instantiate());
	}

	public void SetState(GameState newState)
	{
		if (_state == newState)
			return;

		_state = newState;
		GameFlow.State = newState;
		switch (newState)
		{
			case GameState.Menu:
				GetTree().Paused = false;
				GetTree().ChangeSceneToFile("res://scenes/MainMenu.tscn");
				break;
			case GameState.Playing:
				GetTree().Paused = false;
				break;
			case GameState.Paused:
				GetTree().Paused = true;
				break;
			case GameState.GameOver:
				GetTree().Paused = false;
				GetTree().ChangeSceneToFile("res://scenes/GameOver.tscn");
				break;
		}
	}

	private void CreateWallsAndProps()
	{
		var chest = GD.Load<PackedScene>("res://scenes/chest.tscn").Instantiate<StaticBody2D>();
		chest.Position = new Vector2(535, 160);
		AddChild(chest);
		CreateSolidRect("Barrel", new Vector2(900, 200), new Vector2(48, 48), new Color(1, 1, 1));

		var torch = new Node2D { Name = "Torch", Position = new Vector2(135, 480) };
		torch.AddChild(new Sprite2D
		{
			Name = "Sprite2D",
			Texture = GD.Load<Texture2D>("res://assets/kenney_torch.png"),
			Scale = new Vector2(2, 2)
		});
		AddChild(torch);
	}

	private void CreateWallTileMap()
	{
		const int tileSize = 16;
		var floorCoords = new Vector2I(4, 4);
		var wallCoords = new Vector2I(1, 1);
		var atlas = new TileSetAtlasSource
		{
			Texture = GD.Load<Texture2D>("res://assets/source/kenney_tiny_dungeon.png"),
			TextureRegionSize = new Vector2I(tileSize, tileSize),
			UseTexturePadding = false
		};
		atlas.CreateTile(floorCoords);
		atlas.CreateTile(wallCoords);

		var tileSet = new TileSet { TileSize = new Vector2I(tileSize, tileSize) };
		tileSet.AddPhysicsLayer();
		tileSet.SetPhysicsLayerCollisionLayer(0, 1);
		tileSet.SetPhysicsLayerCollisionMask(0, 0);
		tileSet.AddSource(atlas, 0);

		var wallTile = atlas.GetTileData(wallCoords, 0);
		wallTile.SetCollisionPolygonsCount(0, 1);
		wallTile.SetCollisionPolygonPoints(0, 0, new[]
		{
			new Vector2(-tileSize / 2, -tileSize / 2),
			new Vector2(tileSize / 2, -tileSize / 2),
			new Vector2(tileSize / 2, tileSize / 2),
			new Vector2(-tileSize / 2, tileSize / 2)
		});

		var tileMap = GetNodeOrNull<TileMapLayer>("DungeonWalls");
		if (tileMap == null)
			tileMap = new TileMapLayer { Name = "DungeonWalls" };
		tileMap.TileSet = tileSet;

		for (var x = 0; x < 68; x++)
		{
			for (var y = 0; y < 45; y++)
			{
				var border = x == 0 || x == 67 || y == 0 || y == 44;
				tileMap.SetCell(new Vector2I(x, y), 0, border ? wallCoords : floorCoords);
			}
		}

		if (tileMap.GetParent() == null)
			AddChild(tileMap);
	}

	private void CreateSolidRect(string objectName, Vector2 position, Vector2 size, Color color)
	{
		var body = new StaticBody2D
		{
			Name = objectName,
			Position = position,
			CollisionLayer = 1,
			CollisionMask = 0
		};
		body.AddChild(new CollisionShape2D
		{
			Name = "CollisionShape2D",
			Shape = new RectangleShape2D { Size = size }
		});

		var texture = GD.Load<Texture2D>("res://assets/kenney_barrel.png");
		var sprite = new Sprite2D
		{
			Name = "Sprite2D",
			Texture = texture,
			Scale = size / texture.GetSize(),
			Modulate = color
		};
		body.AddChild(sprite);
		AddChild(body);
	}

	private void CreateEnemies()
	{
		AddStandingEnemy("BogGuardA", new Vector2(720, 245), new Color(0.55f, 0.32f, 0.25f));
		AddStandingEnemy("BogGuardB", new Vector2(830, 555), new Color(0.43f, 0.34f, 0.24f));
		CreatePatrol(new Vector2(265, 390), new Vector2(160, 0), new Vector2(360, 0), "ReedPatrolA");
		CreatePatrol(new Vector2(660, 350), new Vector2(0, 0), new Vector2(185, 0), "ReedPatrolB");
	}

	private void AddStandingEnemy(string enemyName, Vector2 position, Color color)
	{
		var enemy = GD.Load<PackedScene>("res://scenes/enemy_standing.tscn").Instantiate<EnemyStanding>();
		enemy.Name = enemyName;
		enemy.Position = position;
		enemy.FurColor = color;
		enemy.ContactDamage = 10;
		enemy.AttackRadius = 55;
		AddChild(enemy);
	}

	private void CreatePatrol(Vector2 start, Vector2 endA, Vector2 endB, string patrolName)
	{
		var path = new Path2D
		{
			Name = patrolName + "Path",
			Position = start,
			Curve = new Curve2D()
		};
		path.Curve.AddPoint(endA);
		path.Curve.AddPoint(endB);

		var line = new Line2D
		{
			Name = "PatrolRoute",
			Points = new[] { endA, endB },
			Width = 2,
			DefaultColor = new Color(0.50f, 0.63f, 0.40f, 0.45f)
		};
		path.AddChild(line);

		var follower = new EnemyPatrol
		{
			Name = patrolName,
			Loop = false,
			Rotates = false,
			Speed = 50
		};
		path.AddChild(follower);
		var patrolEnemy = GD.Load<PackedScene>("res://scenes/enemy_standing.tscn").Instantiate<EnemyStanding>();
		patrolEnemy.Name = "CapybaraGuard";
		patrolEnemy.FurColor = new Color(0.61f, 0.39f, 0.23f);
		patrolEnemy.ContactDamage = 10;
		patrolEnemy.AttackRadius = 48;
		follower.AddChild(patrolEnemy);
		AddChild(path);
	}

	private void CreateHazards()
	{
		var spikesScene = GD.Load<PackedScene>("res://scenes/spikes.tscn");
		var firstSpikes = spikesScene.Instantiate<Spikes>();
		firstSpikes.Position = new Vector2(230, 250);
		AddChild(firstSpikes);

		var secondSpikes = spikesScene.Instantiate<Spikes>();
		secondSpikes.Name = "Spikes2";
		secondSpikes.Position = new Vector2(440, 565);
		AddChild(secondSpikes);

		var acid = GD.Load<PackedScene>("res://scenes/acid.tscn").Instantiate<Acid>();
		acid.Name = "AcidPuddle";
		acid.Position = new Vector2(710, 455);
		AddChild(acid);
	}

	private void CreatePickups()
	{
		_coinsContainer = new Node2D { Name = "Coins" };
		_pickupsContainer = new Node2D { Name = "PickupItems" };
		AddChild(_coinsContainer);
		AddChild(_pickupsContainer);

		AddPickup("CoinA", new Vector2(160, 310), "coin");
		AddPickup("CoinB", new Vector2(455, 315), "coin");
		AddPickup("CoinC", new Vector2(900, 325), "coin");
		AddPickup("CoinD", new Vector2(620, 610), "coin");
		AddPickup("HealingBerry", new Vector2(390, 125), "health", 20);
		AddPickup("BlueShell", new Vector2(945, 535), "shield", 10);
		AddPickup("SpeedCattail", new Vector2(530, 390), "speed");
		AddPickup("CapybaraSpirit", new Vector2(980, 380), "power", 3);
	}

	private void AddPickup(string itemName, Vector2 position, string itemType, int amount = 10)
	{
		var pickup = GD.Load<PackedScene>("res://scenes/pickup_item.tscn").Instantiate<PickupItem>();
		pickup.Name = itemName;
		pickup.Position = position;
		pickup.ItemType = itemType;
		pickup.Amount = amount;
		(itemType == "coin" ? _coinsContainer : _pickupsContainer).AddChild(pickup);
	}

	private void CreateMovableCrate()
	{
		var crate = GD.Load<PackedScene>("res://scenes/crate.tscn").Instantiate<Crate>();
		crate.Name = "FloatingLog";
		crate.Position = new Vector2(475, 465);
		crate.SpawnPos = crate.Position;
		AddChild(crate);
	}
}
