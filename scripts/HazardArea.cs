using Godot;

public partial class HazardArea : Area2D
{
	[Export] public int Damage { get; set; } = 20;
	[Export] public bool DisappearAfterTrigger { get; set; }
	[Export] public float Radius { get; set; } = 24f;
	[Export] public string HazardKind { get; set; } = "spikes";

	public override void _Ready()
	{
		CollisionLayer = 4;
		CollisionMask = 2;
		Monitoring = true;

		if (GetNodeOrNull<CollisionShape2D>("CollisionShape2D") == null)
		{
			AddChild(new CollisionShape2D
			{
				Name = "CollisionShape2D",
				Shape = new CircleShape2D { Radius = Radius }
			});
		}

		var sprite = GetNodeOrNull<Sprite2D>("Sprite2D");
		if (sprite == null)
		{
			sprite = new Sprite2D { Name = "Sprite2D" };
			AddChild(sprite);
		}
		sprite.Texture = GD.Load<Texture2D>(HazardKind == "acid"
			? "res://assets/kenney_acid.png"
			: "res://assets/kenney_spikes.png");
		sprite.Scale = new Vector2(3, 3);

		BodyEntered += OnBodyEntered;
	}

	private void OnBodyEntered(Node2D body)
	{
		if (!body.IsInGroup("player") || body is not Player player)
			return;

		player.TakeDamage(Damage);
		if (DisappearAfterTrigger)
		{
			SetDeferred("monitoring", false);
			QueueFree();
		}
	}
}
