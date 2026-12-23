using Godot;

public partial class Hud : Control
{
	private Player _player = null!;
	private TextureProgressBar _healthBar = null!;
	private TextureProgressBar _shieldBar = null!;
	private Label _healthLabel = null!;
	private Label _shieldLabel = null!;
	private Label _coinLabel = null!;
	private Label _scoreLabel = null!;
	private Label _speedLabel = null!;
	private Control _pauseOverlay = null!;

	public override void _Ready()
	{
		ProcessMode = ProcessModeEnum.Always;
		SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);

		var canvas = GetNodeOrNull<CanvasLayer>("CanvasLayer");
		if (canvas == null)
		{
			canvas = new CanvasLayer { Name = "CanvasLayer", Layer = 1 };
			AddChild(canvas);
		}

		var ui = new Control { Name = "HUDContent" };
		ui.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
		canvas.AddChild(ui);
		BuildStatusPanel(ui);
		BuildPauseControls(ui);
		BuildTouchControls(canvas);

		BindLocalPlayer();
	}

	public override void _Process(double delta)
	{
		if (_player == null)
			BindLocalPlayer();
		if (_player != null)
		{
			_speedLabel.Text = _player.SpeedTimeLeft > 0
				? $"Ускорение: {_player.SpeedTimeLeft:0.0} с"
				: "Ускорение: готово";
		}
	}

	private void BindLocalPlayer()
	{
		foreach (var node in GetTree().GetNodesInGroup("player"))
		{
			if (node is not Player candidate || !candidate.IsMultiplayerAuthority())
				continue;

			_player = candidate;
			_player.StatsChanged += UpdateUi;
			UpdateUi();
			return;
		}
	}

	private void BuildStatusPanel(Control parent)
	{
		var panel = new PanelContainer
		{
			Name = "StatsPanel",
			Position = new Vector2(18, 16),
			Size = new Vector2(340, 250)
		};
		panel.AddThemeStyleboxOverride("panel", MakePanelStyle(new Color(0.08f, 0.13f, 0.11f, 0.91f)));
		parent.AddChild(panel);

		var rows = new VBoxContainer { Name = "StatsRows" };
		rows.AddThemeConstantOverride("separation", 8);
		panel.AddChild(rows);

		var hpAndShield = new HBoxContainer { Name = "HP_DP" };
		hpAndShield.AddThemeConstantOverride("separation", 20);
		rows.AddChild(hpAndShield);

		var healthColumn = new VBoxContainer { Name = "Health" };
		healthColumn.AddThemeConstantOverride("separation", 4);
		hpAndShield.AddChild(healthColumn);
		healthColumn.AddChild(MakeLabel("Здоровье", 15));
		_healthBar = MakeProgressBar(GD.Load<Texture2D>("res://assets/progress_health.png"), 100);
		healthColumn.AddChild(_healthBar);
		_healthLabel = MakeLabel("100 / 100", 14);
		healthColumn.AddChild(_healthLabel);

		var shieldColumn = new VBoxContainer { Name = "Shield" };
		shieldColumn.AddThemeConstantOverride("separation", 4);
		hpAndShield.AddChild(shieldColumn);
		shieldColumn.AddChild(MakeLabel("Щит", 15));
		_shieldBar = MakeProgressBar(GD.Load<Texture2D>("res://assets/progress_shield.png"), 100);
		shieldColumn.AddChild(_shieldBar);
		_shieldLabel = MakeLabel("0", 14);
		shieldColumn.AddChild(_shieldLabel);

		var items = new HBoxContainer { Name = "Items" };
		items.AddThemeConstantOverride("separation", 10);
		rows.AddChild(items);

		var logos = new VBoxContainer { Name = "Logos" };
		var coinIcon = new TextureRect
		{
			Name = "CoinIcon",
			Texture = GD.Load<Texture2D>("res://assets/kenney_coin.png"),
			CustomMinimumSize = new Vector2(28, 28),
			ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
			StretchMode = TextureRect.StretchModeEnum.KeepAspectCentered
		};
		logos.AddChild(coinIcon);
		items.AddChild(logos);

		var labels = new VBoxContainer { Name = "Labels" };
		_coinLabel = MakeLabel("Монеты: 0", 15);
		_scoreLabel = MakeLabel("Счёт: 0", 15);
		labels.AddChild(_coinLabel);
		labels.AddChild(_scoreLabel);
		items.AddChild(labels);

		_speedLabel = MakeLabel("Ускорение: готово", 14);
		rows.AddChild(_speedLabel);
	}

	private void BuildPauseControls(Control parent)
	{
		var pauseButton = MakeButton("Пауза Ⅱ", new Vector2(930, 20), new Vector2(132, 44));
		parent.AddChild(pauseButton);
		pauseButton.Pressed += TogglePause;

		_pauseOverlay = new Control
		{
			Name = "PauseOverlay",
			Visible = false,
			MouseFilter = MouseFilterEnum.Stop
		};
		_pauseOverlay.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
		parent.AddChild(_pauseOverlay);
		_pauseOverlay.AddChild(new ColorRect
		{
			Color = new Color(0.03f, 0.07f, 0.06f, 0.78f),
			Position = Vector2.Zero,
			Size = new Vector2(1080, 720)
		});

		var title = MakeLabel("Передышка у камышей", 34);
		title.Position = new Vector2(340, 275);
		title.Size = new Vector2(400, 55);
		title.HorizontalAlignment = HorizontalAlignment.Center;
		_pauseOverlay.AddChild(title);

		var resume = MakeButton("Продолжить", new Vector2(410, 355), new Vector2(260, 56));
		resume.Name = "Resume";
		_pauseOverlay.AddChild(resume);
		resume.Pressed += TogglePause;
	}

	private void BuildTouchControls(CanvasLayer canvas)
	{
		AddTouchButton(canvas, "ui_left", new Vector2(64, 620), Vector2.Left);
		AddTouchButton(canvas, "ui_right", new Vector2(144, 620), Vector2.Right);
		AddTouchButton(canvas, "ui_up", new Vector2(104, 575), Vector2.Up);
		AddTouchButton(canvas, "ui_down", new Vector2(104, 665), Vector2.Down);
	}

	private void AddTouchButton(CanvasLayer canvas, string action, Vector2 position, Vector2 direction)
	{
		var directionName = direction.X < -0.5f ? "left"
			: direction.X > 0.5f ? "right"
			: direction.Y < -0.5f ? "up" : "down";
		var button = new TouchScreenButton
		{
			Name = action + "Touch",
			Action = action,
			Position = position,
			PassbyPress = true,
			Shape = new CircleShape2D { Radius = 31 },
			TextureNormal = GD.Load<Texture2D>($"res://assets/touch_{directionName}_normal.png"),
			TexturePressed = GD.Load<Texture2D>($"res://assets/touch_{directionName}_pressed.png"),
			VisibilityMode = TouchScreenButton.VisibilityModeEnum.TouchscreenOnly
		};
		canvas.AddChild(button);
	}

	private void TogglePause()
	{
		var paused = !GetTree().Paused;
		var main = GetTree().GetFirstNodeInGroup("game") as Main;
		if (main != null)
			main.SetState(paused ? GameState.Paused : GameState.Playing);
		else
			GetTree().Paused = paused;
		_pauseOverlay.Visible = paused;
	}

	private void UpdateUi()
	{
		if (_player == null)
			return;

		_healthBar.MaxValue = _player.MaxHealth;
		_healthBar.Value = _player.Health;
		_shieldBar.MaxValue = Mathf.Max(100, _player.Shield);
		_shieldBar.Value = _player.Shield;
		_healthLabel.Text = $"{_player.Health} / {_player.MaxHealth}";
		_shieldLabel.Text = _player.Shield.ToString();
		_coinLabel.Text = $"Монеты: {_player.Coins}";
		_scoreLabel.Text = $"Счёт: {_player.Score}";
	}

	private static TextureProgressBar MakeProgressBar(Texture2D progressTexture, double maxValue)
	{
		const int width = 32;
		const int height = 112;
		return new TextureProgressBar
		{
			MinValue = 0,
			MaxValue = maxValue,
			Value = maxValue,
			CustomMinimumSize = new Vector2(width, height),
			FillMode = (int)TextureProgressBar.FillModeEnum.BottomToTop,
			TextureUnder = GD.Load<Texture2D>("res://assets/progress_under.png"),
			TextureProgress = progressTexture,
			TextureOver = GD.Load<Texture2D>("res://assets/progress_frame.png")
		};
	}

	private static Label MakeLabel(string text, int fontSize)
	{
		var label = new Label { Text = text };
		label.AddThemeFontSizeOverride("font_size", fontSize);
		label.AddThemeColorOverride("font_color", new Color(0.96f, 0.92f, 0.80f));
		return label;
	}

	private static Button MakeButton(string text, Vector2 position, Vector2 size)
	{
		var button = new Button
		{
			Text = text,
			Position = position,
			Size = size,
			FocusMode = FocusModeEnum.None
		};
		button.AddThemeFontSizeOverride("font_size", 18);
		button.AddThemeColorOverride("font_color", new Color(0.98f, 0.94f, 0.82f));
		button.AddThemeStyleboxOverride("normal", MakePanelStyle(new Color(0.25f, 0.43f, 0.33f)));
		button.AddThemeStyleboxOverride("hover", MakePanelStyle(new Color(0.31f, 0.53f, 0.40f)));
		button.AddThemeStyleboxOverride("pressed", MakePanelStyle(new Color(0.17f, 0.31f, 0.24f)));
		return button;
	}

	private static StyleBoxFlat MakePanelStyle(Color color)
	{
		return new StyleBoxFlat
		{
			BgColor = color,
			CornerRadiusTopLeft = 10,
			CornerRadiusTopRight = 10,
			CornerRadiusBottomLeft = 10,
			CornerRadiusBottomRight = 10,
			ContentMarginLeft = 10,
			ContentMarginRight = 10,
			ContentMarginTop = 8,
			ContentMarginBottom = 8
		};
	}
}
