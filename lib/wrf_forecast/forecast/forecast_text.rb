require 'wrf_forecast/data/forecast_repository'
require 'wrf_forecast/data/directions'
require 'wrf_forecast/threshold'
require 'wrf_forecast/text'

module WrfForecast

  # This class handles the creation of the combined forecast text for the given input
  class ForecastText

    # @return [String] a copy of the forecast header text
    attr_reader :header
    # @return [String] a copy of the forecast body text
    attr_reader :body
    # @return [String] a the warning text
    attr_reader :warnings

    # initialization
    # @param [WrfMetaData] meta_data the meta data for the forecast
    # @param [ForecastRepository] forecast_repository the repository with
    # the rehashed forecast data
    # @param [ThresholdHandler] threshold_handler the handler with the indicators
    def initialize(meta_data, forecast_repository, threshold_handler)
      @forecast_repository = forecast_repository
      initialize_pressure_text(forecast_repository, threshold_handler)
      initialize_air_temperature_text(forecast_repository, threshold_handler)
      initialize_apparent_temperature_text(forecast_repository, threshold_handler)
      initialize_wind_text(forecast_repository, threshold_handler)
      initialize_rain_text(forecast_repository, threshold_handler)
      @suntime_text = WrfForecast::Text::SuntimeText.new(meta_data)
      create_header(meta_data)
      create_body
      create_warnings
    end

    # method to create the complete forecast text
    # @param [Boolean] day_parts include the forecast for each part of the day
    # @return [String] the combined forecast text
    def get_complete_text(day_parts: false)
      text = @header.dup
      text.concat(".\n\n")
      text.concat(@body)
      text.concat("\n\n").concat(create_day_parts_text) if (day_parts)
      text
    end

    private

    # @return [String] the localized forecast for each part of the day
    def create_day_parts_text
      directions = WrfForecast::Directions.new
      @forecast_repository.day_parts.map do |data|
        minimum, maximum = data[:temperature]
        I18n.t("forecast_text.day_part", date: data[:date], part: I18n.t("daytime.#{data[:part]}"),
               minimum: (minimum - 273.15).floor, maximum: (maximum - 273.15).ceil,
               direction: directions.get_direction_string(data[:direction]),
               wind: (data[:wind] * 3.6).ceil, rain: data[:rain].round(1))
      end.join("\n")
    end

    # @return [PressureText] the class generating the pressure forecast text
    attr_reader :pressure_text
    # @return [AirTemperatureText] the class generating the temperature forecast text
    attr_reader :air_temperature_text
    # @return [WindText] the class generating the wind forecast text
    attr_reader :wind_text
    # @return [RainText] the class generating the rain forecast text
    attr_reader :rain_text
    # @return [SuntimeText] the class generating the suntime text
    attr_reader :suntime_text

    # method to create the header line for the text forecast
    # @param [WrfMetaData] meta_data the meta data for the forecast
    def create_header(meta_data)
      station = meta_data.station
      start_date = meta_data.start_date
      @header = I18n.t("forecast_text.main.header_start")
      @header.concat(station.name)
      @header.concat(I18n.t("forecast_text.main.header_conn"))
      @header.concat(start_date.to_s)
      nil
    end

    # method to create the body text for the text forecast
    def create_body
      @body = @suntime_text.text.concat("\n")
      @body.concat(@air_temperature_text.text).concat("\n")
      @body.concat(@pressure_text.text).concat("\n")
      @body.concat(@wind_text.text).concat("\n")
      @body.concat(@rain_text.text).concat("\n")
      @body.concat(@apparent_temperature_text.text)
      nil
    end

    # method to create the warning text for the forecast
    def create_warnings
      @warnings= ""
      @warnings.concat("\n") if (!@air_temperature_text.warnings.empty?)
      @warnings.concat(@air_temperature_text.warnings)
      @warnings.concat("\n") if (!@wind_text.warnings.empty?)
      @warnings.concat(@wind_text.warnings)
      @warnings.concat("\n") if (!@rain_text.warnings.empty?)
      @warnings.concat(@rain_text.warnings)
      @warnings.concat("\n") if (!@apparent_temperature_text.warnings.empty?)
      @warnings.concat(@apparent_temperature_text.warnings)
      if (@warnings.empty?)
        @warnings = "#{I18n.t("forecast_text.main.warnings")}-"
      else
        @warnings = I18n.t("forecast_text.main.warnings").concat(@warnings)
      end
      nil
    end

    # method to create the text for the pressure
    # @param [ForecastRepository] repository the repository with the rehashed forecast data
    # @param [ThresholdHandler] handler the handler with the indicators
    def initialize_pressure_text(repository, handler)
      extreme_values = repository.extreme_values[:pressure]
      pressure_data = repository.forecast_data[:pressure]
      threshold = handler.pressure_threshold.indicators
      @pressure_text = WrfForecast::Text::PressureText.new(extreme_values, pressure_data, threshold)
      nil
    end

    # method to create the text for the apparent temperature
    # @param [ForecastRepository] repository the repository with the rehashed forecast data
    # @param [ThresholdHandler] handler the handler with the indicators
    def initialize_apparent_temperature_text(repository, handler)
      extreme_values = repository.extreme_values[:apparent_temperature]
      threshold = handler.apparent_temperature_threshold.indicators
      @apparent_temperature_text = WrfForecast::Text::ApparentTemperatureText.new(extreme_values, threshold)
      nil
    end

    # method to create the text for the air temperature
    # @param [ForecastRepository] repository the repository with the rehashed forecast data
    # @param [ThresholdHandler] handler the handler with the indicators
    def initialize_air_temperature_text(repository, handler)
      extreme_values = repository.extreme_values[:air_temperature]
      threshold = handler.air_temperature_threshold.indicators
      @air_temperature_text = WrfForecast::Text::AirTemperatureText.new(extreme_values, threshold)
      nil
    end

    # method to create the text for the wind
    # @param [ForecastRepository] repository the repository with the rehashed forecast data
    # @param [ThresholdHandler] handler the handler with the indicators
    def initialize_wind_text(repository, handler)
      extreme_values = repository.extreme_values[:wind_speed]
      prevalent_direction = repository.prevalent_direction
      threshold = handler.wind_threshold.indicators
      @wind_text = WrfForecast::Text::WindText.new(extreme_values, prevalent_direction, threshold)
      nil
    end

    # method to create the text for the precipitation
    # @param [ForecastRepository] repository the repository with the rehashed forecast data
    # @param [ThresholdHandler] handler the handler with the indicators
    def initialize_rain_text(repository, handler)
      extreme_values = repository.extreme_values[:rain]
      hourly_rain = repository.hourly_rain
      threshold = handler.rain_threshold.indicators
      @rain_text = WrfForecast::Text::RainText.new(extreme_values, hourly_rain, threshold)
      nil
    end

  end

end
