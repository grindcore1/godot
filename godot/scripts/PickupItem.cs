using Godot;

public partial class PickupItem : Area2D
{
	[Export] public string ItemType { get; set; } = "coin";
	[Export] public int Amount { get; set; } = 10;

	private bool _collected;

	public override void _Ready()
	{
		CollisionLayer = 8;
		CollisionMask = 0;
		Monitoring = false;
		Monitorable = true;

		if (GetNodeOrNull<CollisionShape2D>("CollisionShape2D") == null)
		{
			AddChild(new CollisionShape2D
			{
				Name = "CollisionShape2D",
				Shape = new CircleShape2D { Radius = 19 }
			});
		}

		var sprite = GetNodeOrNull<Sprite2D>("Sprite2D");
		if (sprite == null)
		{
			sprite = new Sprite2D { Name = "Sprite2D" };
			AddChild(sprite);
		}
		sprite.Texture = ItemType switch
		{
			"coin" => GD.Load<Texture2D>("res://assets/kenney_coin.png"),
			"health" => GD.Load<Texture2D>("res://assets/kenney_health.png"),
			"shield" => GD.Load<Texture2D>("res://assets/kenney_shield.png"),
			"speed" => GD.Load<Texture2D>("res://assets/kenney_speed.png"),
			"power" => GD.Load<Texture2D>("res://assets/kenney_power.png"),
			_ => GD.Load<Texture2D>("res://assets/kenney_coin.png")
		};
		sprite.Scale = new Vector2(2, 2);
		var floatTween = CreateTween().SetLoops();
		floatTween.TweenProperty(this, "position:y", Position.Y - 5f, 0.55)
			.SetTrans(Tween.TransitionType.Sine)
			.SetEase(Tween.EaseType.InOut);
		floatTween.TweenProperty(this, "position:y", Position.Y, 0.55)
			.SetTrans(Tween.TransitionType.Sine)
			.SetEase(Tween.EaseType.InOut);
	}

	public void Collect(Player player)
	{
		if (_collected || !IsInsideTree())
			return;

		_collected = true;
		ApplyEffect(player);
		AnimateAndRemove();
	}

	private void AnimateAndRemove()
	{
		var tween = CreateTween();
		tween.TweenProperty(this, "modulate:a", 0.0f, 0.28);
		tween.TweenCallback(Callable.From(QueueFree));
	}

	private void ApplyEffect(Player player)
	{
		switch (ItemType)
		{
			case "coin":
				player.AddCoin(1);
				break;
			case "health":
				player.Heal(Amount);
				break;
			case "shield":
				player.AddShield(Amount);
				break;
			case "speed":
				player.BoostSpeed(5);
				break;
			case "power":
				player.AddPower(Amount);
				break;
			default:
				player.AddScore(Amount);
				break;
		}
	}
}
