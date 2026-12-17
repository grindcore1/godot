using Godot;

public partial class EnemyStanding : CharacterBody2D
{
	[Export] public int ContactDamage { get; set; } = 10;
	[Export] public Color FurColor { get; set; } = new(0.48f, 0.31f, 0.22f);
	[Export] public float AttackRadius { get; set; } = 52f;

	public override void _Ready()
	{
		CollisionLayer = 4;
		CollisionMask = 3;

		if (GetNodeOrNull<CollisionShape2D>("CollisionShape2D") == null)
		{
			AddChild(new CollisionShape2D
			{
				Name = "CollisionShape2D",
				Shape = new CircleShape2D { Radius = 15 }
			});
		}

		var sprite = GetNodeOrNull<Sprite2D>("Sprite2D");
		if (sprite == null)
		{
			sprite = new Sprite2D
			{
				Name = "Sprite2D",
				Texture = GD.Load<Texture2D>("res://assets/capybara.png"),
				Scale = new Vector2(0.5f, 0.5f)
			};
			AddChild(sprite);
		}

		sprite.Modulate = FurColor;
		var attackZone = GetNodeOrNull<Area2D>("AttackZone");
		if (attackZone == null)
		{
			attackZone = new Area2D
			{
				Name = "AttackZone",
				CollisionLayer = 4,
				CollisionMask = 2
			};
			attackZone.AddChild(new CollisionShape2D
			{
				Name = "CollisionShape2D",
				Shape = new CircleShape2D { Radius = AttackRadius }
			});
			AddChild(attackZone);
		}
		var attackShape = attackZone.GetNodeOrNull<CollisionShape2D>("CollisionShape2D");
		if (attackShape?.Shape is CircleShape2D circle)
			circle.Radius = AttackRadius;

		attackZone.BodyEntered += OnAttackZoneBodyEntered;
	}

	private void OnAttackZoneBodyEntered(Node2D body)
	{
		if (body.IsInGroup("player") && body is Player player)
			player.TakeDamage(ContactDamage);
	}
}
