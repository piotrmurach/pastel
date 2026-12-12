# frozen_string_literal: true

RSpec.describe Pastel::ColorParser, "::parse" do
  subject(:parser) { described_class }

  it "parses string with no color" do
    expect(parser.parse("foo")).to eq([{text: "foo"}])
  end

  it "parses simple color" do
    expect(parser.parse("\e[32mfoo\e[0m")).to eq([
     {foreground: :green, text: "foo"}
    ])
  end

  it "parses colors with codes containing a zero digit" do
    expect(parser.parse("\e[30mfoo\e[0m")).to eq([
      {foreground: :black, text: "foo"}
    ])
    expect(parser.parse("\e[90mfoo\e[0m")).to eq([
      {foreground: :bright_black, text: "foo"}
    ])
    expect(parser.parse("\e[40mfoo\e[0m")).to eq([
      {background: :on_black, text: "foo"}
    ])
    expect(parser.parse("\e[100mfoo\e[0m")).to eq([
      {background: :on_bright_black, text: "foo"}
    ])
  end

  it "parses simple color and style" do
    expect(parser.parse("\e[32;1mfoo\e[0m")).to eq([
      {foreground: :green, style: :bold, text: "foo"}
    ])
  end

  it "parses chained colors in shorthand syntax" do
    expect(parser.parse("\e[32;44mfoo\e[0m")).to eq([
      {foreground: :green, background: :on_blue, text: "foo"}
    ])
  end

  it "parses chained colors in regular syntax" do
    expect(parser.parse("\e[32m\e[44mfoo\e[0m")).to eq([
      {foreground: :green, background: :on_blue, text: "foo"}
    ])
  end

  it "parses many colors" do
    expect(parser.parse("\e[32mfoo\e[0m \e[31mbar\e[0m")).to eq([
      {foreground: :green, text: "foo"},
      {text: " "},
      {foreground: :red, text: "bar"}
    ])
  end

  it "parses nested colors with one reset" do
    expect(parser.parse("\e[32mfoo\e[31mbar\e[0m")).to eq([
      {foreground: :green, text: "foo"},
      {foreground: :red, text: "bar"}
    ])
  end

  it "parses nested colors with two resets" do
    expect(parser.parse("\e[32mfoo\e[31mbar\e[0m\e[0m")).to eq([
      {foreground: :green, text: "foo"},
      {foreground: :red, text: "bar"}
    ])
  end

  it "parses unrest color" do
    expect(parser.parse("\e[32mfoo")).to eq([
      {foreground: :green, text: "foo"}
    ])
  end

  it "parses malformed control sequence" do
    expect(parser.parse("\eA foo bar ESC\e")).to eq([
      {text: "\eA foo bar ESC\e"}
    ])
  end

  it "parses styles from parent text in nested text" do
    pastel = Pastel.new(enabled: true)
    colored = pastel.bold.on_yellow("foo" + pastel.blue("bar") + "baz")
    parsed = parser.parse(colored)

    expect(parsed).to eq([
      {text: "foo", style: :bold, background: :on_yellow},
      {text: "bar", foreground: :blue, style: :bold, background: :on_yellow},
      {text: "baz", style: :bold, background: :on_yellow}
    ])
  end

  it "parses color when overriden in nested text" do
    pastel = Pastel.new(enabled: true)
    colored = pastel.yellow.on_red("foo" + pastel.green.bold.on_cyan("bar") + "baz")
    parsed = parser.parse(colored)

    expect(parsed).to eq([
      {text: "foo", foreground: :yellow, background: :on_red},
      {text: "bar", foreground: :green, style: :bold, background: :on_cyan},
      {text: "baz", foreground: :yellow, background: :on_red}
    ])
  end

  it "parses colors nested with blocks" do
   pastel = Pastel.new(enabled: true)
   colored = pastel.red.on_green("foo") do
               green.on_red("bar ", "baz") do
                 yellow("qux")
               end
             end

    parsed = parser.parse(colored)
    expect(parsed).to eq([
      {text: "foo", foreground: :red, background: :on_green},
      {text: "bar baz", foreground: :green, background: :on_red},
      {text: "qux", foreground: :yellow, background: :on_red}
    ])
  end
end
