require "spec_helper"

describe WrfForecast, "--day-parts" do
  let(:arguments) { ["--day-parts", "-d", "2025-01-01 00:00:00 +0100", "-f", BERLIN_DATA.to_path] }

  it "reports the temperature range, strongest wind, prevailing direction and rain for each part" do
    WrfForecast.initialize(arguments)
    forecast = WrfForecast.output_forecast
    expect(forecast.lines.grep(/^2025/).map(&:chomp)).to eq([
      "2025-01-01 (night) 4 to 8 °C, wind from northeast up to 9 km/h, 0.0 mm of precipitation.",
      "2025-01-01 (morning) 4 to 8 °C, wind from northeast up to 10 km/h, 0.6 mm of precipitation.",
      "2025-01-01 (noon) 7 to 10 °C, wind from north up to 17 km/h, 0.0 mm of precipitation.",
      "2025-01-01 (evening) 1 to 9 °C, wind from northeast up to 16 km/h, 0.0 mm of precipitation."
    ])
    expect(forecast).to end_with(WrfForecast.forecast_handler.text.warnings)
    expect(WrfForecast.output_forecast).to eq(forecast)
  end

  it "uses only the selected hours and keeps dates separate across midnight" do
    WrfForecast.initialize(arguments + ["--offset", "21", "--period", "24"])
    parts = WrfForecast.output_forecast.lines.grep(/^2025/)
    expect(parts.length).to eq(5)
    expect(parts.first).to start_with("2025-01-01 (evening) 1 to 5 °C")
    expect(parts.last).to start_with("2025-01-02 (evening) 0 to 4 °C")
  end

  it "localizes the forecast and excludes rain before the offset" do
    I18n.with_locale(:en) do
      WrfForecast.initialize(arguments + ["--locale", "de", "--offset", "12", "--period", "24"])
      parts = WrfForecast.output_forecast.lines.grep(/^2025/)
      expect(parts.length).to eq(4)
      expect(parts.first.chomp).to eq(
        "2025-01-01 (mittags) 7 bis 10 °C, Wind aus Nord mit bis zu 17 km/h, 0.0 mm Niederschlag."
      )
    end
  end

  it "rejects the text option for JSON output" do
    expect {
      WrfForecast.initialize(arguments + ["--json"])
    }.to raise_error(ArgumentError, /invalid parameter combination/)
  end
end
