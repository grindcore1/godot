using Godot;

public partial class MainMenu : Control
{
	private Label _help = null!;

	public override void _Ready()
	{
		GameFlow.State = GameState.Menu;
		SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);

		var background = new TextureRect
		{
			Name = "CapybaraPhoto",
			Texture = GD.Load<Texture2D>("res://assets/capybara_photo.jpg"),
			ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
			StretchMode = TextureRect.StretchModeEnum.Scale
		};
		background.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
		AddChild(background);

		var shade = new ColorRect
		{
			Color = new Color(0.05f, 0.1f, 0.08f, 0.58f),
			MouseFilter = MouseFilterEnum.Ignore
		};
		shade.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
		AddChild(shade);

		var title = new Label
		{
			Text = "КАПИБАРА В ПОДЗЕМЕЛЬЕ",
			Position = new Vector2(260, 210),
			Size = new Vector2(560, 60),
			HorizontalAlignment = HorizontalAlignment.Center
		};
		title.AddThemeFontSizeOverride("font_size", 34);
		title.AddThemeColorOverride("font_color", new Color(1f, 0.94f, 0.78f));
		AddChild(title);

		var buttons = new VBoxContainer
		{
			Name = "VBoxContainer",
			Position = new Vector2(400, 310),
			Size = new Vector2(280, 172)
		};
		buttons.AddThemeConstantOverride("separation", 10);
		AddChild(buttons);

		var start = MakeButton("Начать игру");
		start.Name = "StartGame";
		start.Pressed += StartGame;
		buttons.AddChild(start);

		var settings = MakeButton("Настройки");
		settings.Name = "Settings";
		settings.Pressed += ToggleHelp;
		buttons.AddChild(settings);

		var exit = MakeButton("Выход");
		exit.Name = "Exit";
		exit.Pressed += () => GetTree().Quit();
		buttons.AddChild(exit);

		_help = new Label
		{
			Text = "Стрелки - движение, Space или Enter - сигнал капибары.",
			Position = new Vector2(260, 510),
			Size = new Vector2(560, 36),
			HorizontalAlignment = HorizontalAlignment.Center,
			Visible = false
		};
		_help.AddThemeFontSizeOverride("font_size", 17);
		_help.AddThemeColorOverride("font_color", new Color(1f, 0.94f, 0.78f));
		AddChild(_help);
	}

	private void StartGame()
	{
		GameFlow.StartGame();
		GetTree().ChangeSceneToFile("res://scenes/main.tscn");
	}

	private void ToggleHelp()
	{
		_help.Visible = !_help.Visible;
	}

	private static Button MakeButton(string text)
	{
		var button = new Button
		{
			Text = text,
			CustomMinimumSize = new Vector2(280, 50),
			FocusMode = FocusModeEnum.None
		};
		button.AddThemeFontSizeOverride("font_size", 19);
		return button;
	}
}
