using Godot;

public partial class Player : CharacterBody2D
{
	[Signal] public delegate void StatsChangedEventHandler();

	[Export] public int MaxHealth { get; set; } = 100;
	[Export] public float Speed { get; set; } = 300f;

	public int Health => _health;
	public int Shield { get; private set; }
	public int Score { get; private set; }
	public int Coins { get; private set; }
	public int Power { get; private set; }
	public double SpeedTimeLeft => _speedTimer?.TimeLeft ?? 0;

	private Timer _invulnerabilityTimer = null!;
	private Timer _speedTimer = null!;
	private Sprite2D _sprite = null!;
	private Area2D _pickupDetector = null!;
	private Vector2 _spriteScale;
	private int _health;
	private bool _invulnerable;
	private bool _dead;

	private float CurrentSpeed => Speed + (_speedTimer.TimeLeft > 0 ? 50f : 0f);

	public override void _Ready()
	{
		AddToGroup("player");
		_health = MaxHealth;

		_sprite = GetNodeOrNull<Sprite2D>("Sprite2D") ?? new Sprite2D
		{
			Name = "Sprite2D",
			Texture = GD.Load<Texture2D>("res://assets/capybara.png"),
			Scale = new Vector2(0.5f, 0.5f)
		};
		if (_sprite.GetParent() == null)
			AddChild(_sprite);
		_spriteScale = _sprite.Scale;

		var multiplayerSynchronizer = GetNodeOrNull<MultiplayerSynchronizer>("MultiplayerSynchronizer");
		multiplayerSynchronizer?.SetMultiplayerAuthority(GetMultiplayerAuthority());

		var camera = GetNodeOrNull<Camera2D>("Camera2D");
		if (camera != null)
		{
			camera.Enabled = IsMultiplayerAuthority();
			if (camera.Enabled)
				camera.MakeCurrent();
		}

		_pickupDetector = GetNodeOrNull<Area2D>("PickupDetector") ?? new Area2D
		{
			Name = "PickupDetector",
			CollisionLayer = 2,
			CollisionMask = 8,
			Monitoring = true,
			Monitorable = false
		};
		if (_pickupDetector.GetParent() == null)
		{
			_pickupDetector.AddChild(new CollisionShape2D
			{
				Shape = new CircleShape2D { Radius = 21 }
			});
			AddChild(_pickupDetector);
		}
		_pickupDetector.AreaEntered += OnPickupZoneAreaEntered;

		_invulnerabilityTimer = new Timer
		{
			Name = "InvulnerabilityTimer",
			OneShot = true,
			WaitTime = 0.85
		};
		_invulnerabilityTimer.Timeout += () =>
		{
			_invulnerable = false;
			_sprite.Modulate = Colors.White;
		};
		AddChild(_invulnerabilityTimer);

		_speedTimer = new Timer
		{
			Name = "SpeedTimer",
			OneShot = true
		};
		_speedTimer.Timeout += UpdateStats;
		AddChild(_speedTimer);

		UpdateStats();
	}

	public override void _PhysicsProcess(double delta)
	{
		if (!IsMultiplayerAuthority())
			return;

		var direction = Input.GetVector("ui_left", "ui_right", "ui_up", "ui_down");
		Velocity = direction * CurrentSpeed;
		MoveAndSlide();

		if (Input.IsActionJustPressed("ui_accept"))
		{
			var networkManager = GetNodeOrNull<Node>("/root/NetworkManager");
			if (networkManager != null && networkManager.Call("is_network_game").AsBool())
				Rpc(nameof(ActionRpc));
			else
				ActionRpc();
		}

		if (_invulnerable && Engine.GetPhysicsFrames() % 8 < 4)
			_sprite.Modulate = new Color(1, 1, 1, 0.45f);
		else if (_invulnerable)
			_sprite.Modulate = Colors.White;
	}

	public override void _Process(double delta)
	{
		_sprite.Position = new Vector2(0, Mathf.Sin((float)Time.GetTicksMsec() / 190f) * 1.2f);
	}

	public void TakeDamage(int amount)
	{
		if (!IsMultiplayerAuthority() || _dead || _invulnerable || amount <= 0)
			return;

		var remainingDamage = amount;
		if (Shield > 0)
		{
			var absorbed = Mathf.Min(Shield, remainingDamage);
			Shield -= absorbed;
			remainingDamage -= absorbed;
		}

		_health = Mathf.Max(0, _health - remainingDamage);
		GD.Print($"Здоровье: {_health}");
		_invulnerable = true;
		_invulnerabilityTimer.Start();
		UpdateStats();

		if (_health <= 0)
			Die();
	}

	public void Heal(int amount)
	{
		if (amount <= 0)
			return;

		_health = Mathf.Min(MaxHealth, _health + amount);
		UpdateStats();
	}

	public void AddShield(int amount)
	{
		if (amount <= 0)
			return;

		Shield += amount;
		UpdateStats();
	}

	public void AddScore(int amount)
	{
		Score += amount;
		UpdateStats();
	}

	public void AddCoin(int amount = 1)
	{
		Coins += amount;
		Score += amount * 10;
		UpdateStats();
	}

	public void AddPower(int amount)
	{
		Power += amount;
		UpdateStats();
	}

	public void BoostSpeed(float duration)
	{
		_speedTimer.Start(duration);
		UpdateStats();
	}

	[Rpc(MultiplayerApi.RpcMode.AnyPeer, CallLocal = true, TransferMode = MultiplayerPeer.TransferModeEnum.Reliable)]
	public void ActionRpc()
	{
		var senderId = Multiplayer.GetRemoteSenderId();
		if (senderId == 0 && !IsMultiplayerAuthority())
			return;
		if (senderId != 0 && senderId != GetMultiplayerAuthority())
			return;

		GD.Print($"{Name} подаёт сигнал!");
		var tween = CreateTween();
		tween.TweenProperty(_sprite, "scale", _spriteScale * 1.25f, 0.12);
		tween.TweenProperty(_sprite, "scale", _spriteScale, 0.12);
	}

	private void UpdateStats()
	{
		EmitSignal(SignalName.StatsChanged);
	}

	private void OnPickupZoneAreaEntered(Area2D area)
	{
		if (IsMultiplayerAuthority() && area is PickupItem pickup)
			pickup.Collect(this);
	}

	private void Die()
	{
		if (_dead)
			return;

		_dead = true;
		GD.Print("Игрок погиб!");
		GameFlow.LastScore = Score;
		GameFlow.LastCoins = Coins;
		if (GetTree().GetFirstNodeInGroup("game") is Main main)
			main.SetState(GameState.GameOver);
		else
		{
			GameFlow.SetState(GameState.GameOver);
			GetTree().ChangeSceneToFile("res://scenes/GameOver.tscn");
		}
	}
}
