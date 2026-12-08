# frozen_string_literal: true
# 우아스포츠 시군구 · 시군구×종목 페이지 설정
require_relative 'hub_common'

module WooaHubSite
  class Generator < Jekyll::Generator
    safe true
    priority :low

    def generate(site)
      raw = site.data['facilities']
      return unless raw&.any?

      items = raw.map do |f|
        extra = []
        extra << "면적 #{WooaHub.comma(f['area'].to_f.round)}㎡" if f['area'].to_f >= 1
        extra << "수용 #{WooaHub.comma(f['capacity'].to_i)}명" if f['capacity'].to_i.positive?
        { name: f['name'], url: "/facility/#{f['slug']}/", sido: f['region'], sido_slug: f['regionSlug'],
          city: f['city'].to_s, cat: f['ftype'], cat_slug: f['typeSlug'], addr: f['address'], phone: f['phone'],
          lat: f['lat'], lng: f['lng'], extra: extra.join(' · '), raw: f }
      end

      n = WooaHub::Builder.new(site, items, conf).build
      Jekyll.logger.info 'HubGenerator:', "시군구·종목 페이지 #{n}개"
    end

    private

    def conf
      {
        noun: '공공체육시설',
        cat_label: '종목',
        source: '서울올림픽기념국민체육진흥공단 공공체육시설 데이터 기준입니다. 운영 여부·요금·예약 방법은 바뀔 수 있으니 방문 전 관리 기관에 확인하세요.',
        stats: method(:stats),
        sigungu_faq: method(:sigungu_faq),
        combo_faq: method(:combo_faq)
      }
    end

    def stats(list)
      out = +''
      dongs = WooaHub.tally(list.map { |i| i[:raw]['dong'].to_s[/\A[가-힣0-9]+(읍|면|동)\z/] }).first(8)
      orgs = WooaHub.tally(list.map { |i| i[:raw]['mngOrg'] }).first(3)
      big = list.select { |i| i[:raw]['area'].to_f >= 1 }.max_by { |i| i[:raw]['area'].to_f }
      seats = list.select { |i| i[:raw]['seatCnt'].to_i.positive? }.max_by { |i| i[:raw]['seatCnt'].to_i }
      lines = []
      lines << "시설이 많이 모인 읍면동: #{dongs.map { |d, n| "#{d} #{n}곳" }.join(', ')}" if dongs.size >= 2 && dongs.first[1] >= 2
      lines << "주요 관리 기관: #{orgs.map { |o, n| "#{o} #{n}곳" }.join(', ')}" unless orgs.empty?
      lines << "면적이 가장 넓은 곳: #{big[:name]} (#{WooaHub.comma(big[:raw]['area'].to_f.round)}㎡)" if big && list.size > 1
      lines << "좌석이 가장 많은 곳: #{seats[:name]} (#{WooaHub.comma(seats[:raw]['seatCnt'].to_i)}석)" if seats && list.size > 1
      return out if lines.empty?

      out << '<ul class="hub-facts">'
      lines.each { |l| out << "<li>#{WooaHub.h(l)}</li>" }
      out << '</ul>'
    end

    def sigungu_faq(_sido, city, list, cats)
      [
        ["#{city} 공공체육시설은 몇 곳인가요?", "공공데이터 기준 #{list.size}곳이며 종목은 #{cats.size}가지입니다."],
        ["#{city}에서 가장 많은 종목은 무엇인가요?", "#{cats.first(3).map { |c, n| "#{c} #{n}곳" }.join(', ')} 순입니다."],
        ['공공체육시설은 어떻게 예약하나요?', '시설을 관리하는 지자체나 시설관리공단의 예약 시스템 또는 전화로 신청하는 경우가 많습니다. 시설 상세 페이지의 연락처와 관리 기관을 확인하세요.']
      ]
    end

    def combo_faq(_sido, city, cat, list, near)
      names = list.first(5).map { |i| i[:name] }.join(', ')
      faq = [["#{city}에 #{cat} 시설이 몇 곳 있나요?", "#{list.size}곳이 확인됩니다. #{names}#{list.size > 5 ? ' 등' : ''}입니다."]]
      unless near.empty?
        d, i = near.first
        faq << ["#{city} 밖에서 가까운 #{cat} 시설은 어디인가요?", "#{i[:sido]} #{i[:city]}의 #{i[:name]}이(가) #{city} 중심에서 직선거리 약 #{d.round(1)}km로 가장 가깝습니다."]
      end
      faq << ['이용료와 예약 방법은 어디서 확인하나요?', '공공시설이라도 대관료·강습료와 예약 방식은 시설마다 다릅니다. 방문 전 관리 기관에 문의하세요.']
    end
  end
end
