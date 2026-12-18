"""
Synthetic data generator for the Nirvaana Naturals campaign performance project.
Nirvaana Naturals is a FICTIONAL Indian D2C skincare / haircare / wellness brand.
Benchmarks (CPC, CTR, CVR, COD share, RTO rates, festive spikes) are modelled on
typical Indian D2C patterns. Run:  python generate_data.py
"""
import numpy as np, pandas as pd, json, os, csv

rng = np.random.default_rng(42)
OUT = os.path.join(os.path.dirname(__file__), "..", "data")
START, END = pd.Timestamp("2025-04-01"), pd.Timestamp("2026-03-31")   # Indian FY 2025-26
dates = pd.date_range(START, END)

# ---------------- dimensions ----------------
# city, state, region, tier, spend_share, cpc_mult, cvr_mult, cod_share, rto_rate_on_cod
cities = [
 ("Mumbai","Maharashtra","West","Metro",.16,1.15,1.05,.35,.14),
 ("Delhi NCR","Delhi","North","Metro",.18,1.12,1.00,.42,.17),
 ("Bengaluru","Karnataka","South","Metro",.13,1.12,1.08,.28,.12),
 ("Hyderabad","Telangana","South","Metro",.10,1.00,1.00,.40,.16),
 ("Chennai","Tamil Nadu","South","Metro",.09,1.00,.98,.38,.15),
 ("Pune","Maharashtra","West","Tier-1",.07,.98,1.02,.33,.13),
 ("Kolkata","West Bengal","East","Metro",.06,.92,.92,.52,.21),
 ("Ahmedabad","Gujarat","West","Tier-1",.07,.90,1.00,.48,.18),
 ("Jaipur","Rajasthan","North","Tier-2",.08,.75,.78,.65,.27),
 ("Lucknow","Uttar Pradesh","North","Tier-2",.06,.72,.75,.68,.29),
]
dim_city = pd.DataFrame([c[:4] for c in cities], columns=["city","state","region","city_tier"])

# contribution margin (after COGS, shipping, packaging, payment fees; before ad spend) & logistics cost per RTO
cats = {"Skincare":(.50,95),"Haircare":(.46,90),"Wellness":(.40,85),"Ayurveda":(.44,80)}
dim_cat = pd.DataFrame([(k,v[0],v[1]) for k,v in cats.items()],
        columns=["product_category","contribution_margin_pct","rto_logistics_cost_inr"])

# campaigns: id,name,platform,group,type,objective,stage,cat,start,end,daily_spend,cpc,ctr,atc,cvr,aov,new_share,cod_m,rto_m
S0, E0 = "2025-04-01", "2026-03-31"
camp = [
 ("GA-001","Brand Search - Core","Google Ads","Search","Search","Conversion","Bottom","Skincare",S0,E0,3000,6,.14,.20,.060,920,.22,.9,.7),
 ("GA-002","Brand Search - Haircare","Google Ads","Search","Search","Conversion","Bottom","Haircare",S0,E0,1800,5.5,.13,.20,.055,780,.22,.9,.7),
 ("GA-003","Generic Search - Vitamin C Serum","Google Ads","Search","Search","Conversion","Mid","Skincare",S0,E0,6500,16,.042,.13,.036,899,.65,1.0,1.0),
 ("GA-004","Generic Search - Hair Fall Oil","Google Ads","Search","Search","Conversion","Mid","Haircare",S0,E0,5500,11,.05,.14,.040,699,.65,1.0,1.0),
 ("GA-005","PMax - Skincare Shopping Feed","Google Ads","Shopping / PMax","Performance Max","Conversion","Mid","Skincare",S0,E0,9500,9,.016,.11,.027,960,.45,1.0,1.0),
 ("GA-006","PMax - All Products Broad","Google Ads","Shopping / PMax","Performance Max","Conversion","Mid","Wellness",S0,E0,8000,7,.012,.08,.014,850,.60,1.1,1.1),
 ("GA-007","YouTube - Awareness Shorts","Google Ads","Video","YouTube","Awareness","Top","Skincare",S0,E0,7000,3.5,.006,.04,.0035,900,.90,1.1,1.1),
 ("GA-008","Demand Gen - Ayurveda Stories","Google Ads","Video","Demand Gen","Consideration","Top","Ayurveda","2025-05-15",E0,4500,5,.009,.06,.014,820,.80,1.1,1.0),
 ("MT-001","Prospecting - Reels (Skincare)","Meta Ads","Social - Prospecting","Reels Video","Conversion","Top","Skincare",S0,E0,12000,7.5,.011,.09,.020,949,.80,1.15,1.15),
 ("MT-002","Prospecting - Carousel (Haircare)","Meta Ads","Social - Prospecting","Carousel","Conversion","Top","Haircare",S0,E0,8000,8,.010,.08,.017,760,.80,1.1,1.1),
 ("MT-003","Lookalike 1% - Wellness","Meta Ads","Social - Prospecting","Lookalike","Conversion","Top","Wellness",S0,E0,6000,9,.009,.08,.022,1150,.75,1.1,1.1),
 ("MT-004","Retargeting - Cart Abandoners","Meta Ads","Social - Retargeting","Dynamic Retargeting","Conversion","Bottom","Skincare",S0,E0,4000,5,.02,.25,.050,940,.02,.9,.8),
 ("MT-005","Retargeting - Video Viewers 50%","Meta Ads","Social - Retargeting","Video Retargeting","Conversion","Bottom","Haircare",S0,E0,2500,4.5,.018,.15,.030,800,.05,.9,.8),
 ("MT-006","Advantage+ Shopping - Ayurveda","Meta Ads","Social - Prospecting","Advantage+","Conversion","Mid","Ayurveda",S0,E0,9000,6.5,.013,.10,.025,860,.70,1.0,1.0),
 ("MT-007","Quiz Funnel - WhatsApp Leads","Meta Ads","Social - Prospecting","Lead Gen","Lead Gen","Mid","Skincare","2025-06-15","2025-12-15",3500,6,.012,.07,.011,900,.85,1.2,1.1),
 ("MT-008","Tier-2 Hindi Creatives - Wellness","Meta Ads","Social - Prospecting","Regional Video","Conversion","Top","Wellness","2025-07-01",E0,5000,5,.014,.09,.018,980,.85,1.4,1.3),
 ("AZ-001","Sponsored Products - Auto","Amazon Ads","Marketplace","Sponsored Products","Conversion","Bottom","Skincare",S0,E0,4500,9,.004,.15,.060,749,.55,1,1),
 ("AZ-002","Sponsored Products - Exact (Haircare)","Amazon Ads","Marketplace","Sponsored Products","Conversion","Bottom","Haircare",S0,E0,3500,12,.005,.15,.080,699,.55,1,1),
 ("AZ-003","Sponsored Brands - Video (Wellness)","Amazon Ads","Marketplace","Sponsored Brands","Consideration","Mid","Wellness","2025-06-01",E0,3000,14,.003,.12,.050,1099,.60,1,1),
 ("AZ-004","Sponsored Display - Retargeting","Amazon Ads","Marketplace","Sponsored Display","Conversion","Bottom","Ayurveda",S0,E0,1500,8,.002,.12,.040,780,.25,1,1),
 ("FK-001","Flipkart PLA - Skincare","Flipkart Ads","Marketplace","Product Listing Ads","Conversion","Bottom","Skincare",S0,E0,3000,7,.0035,.12,.045,720,.55,1,1),
 ("FK-002","Flipkart PLA - Haircare","Flipkart Ads","Marketplace","Product Listing Ads","Conversion","Bottom","Haircare",S0,E0,2500,8,.0035,.12,.040,690,.55,1,1),
 ("IN-001","Micro-Influencers - Instagram","Influencer","Influencer","Micro Influencer","Consideration","Mid","Skincare",S0,E0,5000,4.5,.008,.09,.018,900,.75,1.1,1.0),
 ("IN-002","Macro-Influencer - YouTube Reviews","Influencer","Influencer","Macro Influencer","Awareness","Top","Wellness",S0,E0,3500,6,.005,.07,.014,1100,.85,1.1,1.0),
 ("IN-003","Regional Creators - Tamil & Telugu","Influencer","Influencer","Regional Creators","Consideration","Mid","Haircare","2025-08-01",E0,2000,4,.009,.09,.020,720,.80,1.0,1.0),
 ("AF-001","Cashback & Coupon Affiliates","Affiliate","Affiliate","CPA Affiliate","Conversion","Bottom","Skincare",S0,E0,2000,6,.03,.12,.040,780,.30,.8,.9),
 ("AF-002","Content & Review Site Affiliates","Affiliate","Affiliate","CPA Affiliate","Conversion","Mid","Wellness","2025-05-01",E0,1500,5,.02,.10,.030,1050,.60,.9,.9),
]
cols = ["campaign_id","campaign_name","platform","channel_group","campaign_type","objective","funnel_stage",
        "product_category","start_date","end_date","daily_spend","cpc","ctr","atc","cvr","aov","new_share","cod_m","rto_m"]
cdf = pd.DataFrame(camp, columns=cols)
cdf["start_date"] = pd.to_datetime(cdf.start_date); cdf["end_date"] = pd.to_datetime(cdf.end_date)

# ---------------- calendar & events ----------------
events = [  # name, start, end, type, festive_flag
 ("IPL 2025","2025-04-01","2025-06-03","Sports",0),
 ("Mother's Day Week","2025-05-05","2025-05-11","Occasion",0),
 ("Raksha Bandhan","2025-08-02","2025-08-09","Festival",1),
 ("Independence Day Sale","2025-08-12","2025-08-17","Sale",1),
 ("Navratri + Great Indian Festival / BBD","2025-09-23","2025-10-02","Festival",1),
 ("Diwali Peak","2025-10-11","2025-10-23","Festival",1),
 ("Post-Diwali Lull","2025-10-24","2025-11-05","Lull",0),
 ("Black Friday / Cyber Monday","2025-11-27","2025-12-01","Sale",1),
 ("Year-End Sale","2025-12-20","2025-12-31","Sale",1),
 ("Republic Day Sale","2026-01-16","2026-01-26","Sale",1),
 ("Valentine's Week","2026-02-07","2026-02-14","Occasion",0),
]
def ev_on(d):
    return [e for e in events if pd.Timestamp(e[1]) <= d <= pd.Timestamp(e[2])]

def date_factors(d, c):
    """returns spend, cpc, cvr, aov multipliers for a date & campaign"""
    s=p=v=a=1.0
    mk = c["platform"] in ("Amazon Ads","Flipkart Ads")
    if d.dayofweek>=5: s*=1.08; v*=1.05
    if d.dayofweek==0: v*=.98
    if d.day<=7: v*=1.12          # salary-credit window
    elif d.day>=25: v*=.95
    m=d.month
    if c["product_category"]=="Haircare" and m in (7,8,9): v*=1.12     # monsoon hair fall
    if c["product_category"]=="Skincare" and m in (11,12,1): v*=1.10   # dry winter skin
    if c["product_category"]=="Ayurveda" and m in (11,12,1): v*=1.06
    for name,*_ in ev_on(d):
        if name=="IPL 2025" and (c["platform"]=="Meta Ads" or c["channel_group"]=="Video"): p*=1.12; v*=.97
        if name=="Mother's Day Week" and c["product_category"]=="Skincare": s*=1.15
        if name=="Raksha Bandhan": s*=1.2; v*=1.1; a*=1.06
        if name=="Independence Day Sale" and mk: s*=1.3; v*=1.2
        if name.startswith("Navratri"):
            if mk: s*=2.2; p*=1.3; v*=1.5; a*=.95
            else: s*=1.25; v*=1.1
        if name=="Diwali Peak":
            s*= 1.6 if mk else 1.9; p*=1.35; v*=1.25; a*=1.08
        if name=="Post-Diwali Lull": s*=.7; v*=.9
        if name.startswith("Black Friday"): s*=1.35; v*=1.2; p*=1.15
        if name=="Year-End Sale": s*=1.1
        if name=="Republic Day Sale":
            if mk: s*=1.7; v*=1.3; p*=1.2
            else: s*=1.15; v*=1.1
        if name=="Valentine's Week" and c["product_category"]=="Skincare": s*=1.2; v*=1.1
    return s,p,v,a

# ---------------- fact generation ----------------
share = np.array([c[4] for c in cities])[None,:]
cpc_m = np.array([c[5] for c in cities])[None,:]
cvr_m = np.array([c[6] for c in cities])[None,:]
cod_c = np.array([c[7] for c in cities])[None,:]
rto_c = np.array([c[8] for c in cities])[None,:]
city_names = [c[0] for c in cities]
frames=[]
for _,c in cdf.iterrows():
    ds = dates[(dates>=c.start_date)&(dates<=c.end_date)]
    D,C = len(ds),len(cities)
    f = np.array([date_factors(d,c) for d in ds])
    sf,pf,vf,af = [f[:,i][:,None] for i in range(4)]
    t = ((ds-START).days.values/365.0)[:,None]
    if c.campaign_id=="MT-002": vf = vf*(1-.30*t); pf = pf*(1+.25*t)     # creative fatigue
    if c.campaign_id=="MT-006": vf = vf*(1+.20*t)                         # Advantage+ learning
    spend = c.daily_spend*share*sf*rng.lognormal(0,.18,(D,C))
    cpc = c.cpc*cpc_m*pf*rng.lognormal(0,.08,(D,C))
    clicks = np.rint(spend/cpc).astype(int)
    impr = np.maximum(np.rint(clicks/(c.ctr*rng.lognormal(0,.06,(D,C)))).astype(int), clicks)
    atc = rng.binomial(clicks, c.atc)
    cvr = np.clip(c.cvr*cvr_m*vf*rng.lognormal(0,.10,(D,C)), 0, .9*c.atc)
    orders = rng.binomial(atc, cvr/c.atc)
    aov = c.aov*af*rng.lognormal(0,.04,(D,C))
    gross = orders*aov
    new = rng.binomial(orders, c.new_share)
    mk = c.platform in ("Amazon Ads","Flipkart Ads")
    cod_p = np.full((D,C),.22) if mk else np.clip(cod_c*c.cod_m,0,.85)*np.ones((D,C))
    rto_p = np.full((D,C),.14) if mk else np.clip(rto_c*c.rto_m,0,.6)*np.ones((D,C))
    pre_rto = .04 if mk else .03
    cod = rng.binomial(orders, cod_p)
    rto = rng.binomial(cod, rto_p) + rng.binomial(orders-cod, pre_rto)
    rto_rev = np.minimum(rto*aov, gross)
    df = pd.DataFrame({
      "date": np.repeat(ds.values, C), "campaign_id": c.campaign_id, "city": np.tile(city_names, D),
      "impressions": impr.ravel(), "clicks": clicks.ravel(), "spend_inr": spend.ravel().round(2),
      "add_to_carts": atc.ravel(), "orders": orders.ravel(), "new_customer_orders": new.ravel(),
      "cod_orders": cod.ravel(), "rto_orders": rto.ravel(),
      "gross_revenue_inr": gross.ravel().round(2), "rto_revenue_inr": rto_rev.ravel().round(2)})
    frames.append(df)
fact = pd.concat(frames, ignore_index=True).sort_values(["date","campaign_id","city"]).reset_index(drop=True)

# ---------------- dim_campaign / dim_date / budget ----------------
dim_campaign = cdf[["campaign_id","campaign_name","platform","channel_group","campaign_type","objective",
                    "funnel_stage","product_category","start_date","end_date"]].copy()
dim_campaign["status"] = np.where(dim_campaign.end_date<pd.Timestamp("2026-03-31"),"Paused","Active")
dim_campaign["start_date"]=dim_campaign.start_date.dt.strftime("%Y-%m-%d")
dim_campaign["end_date"]=dim_campaign.end_date.dt.strftime("%Y-%m-%d")

rows=[]
for d in dates:
    ev = ev_on(d); nm = ev[-1][0] if ev else ""; ty = ev[-1][3] if ev else ""; fl = int(any(e[4] for e in ev))
    fyq = {4:"Q1",5:"Q1",6:"Q1",7:"Q2",8:"Q2",9:"Q2",10:"Q3",11:"Q3",12:"Q3",1:"Q4",2:"Q4",3:"Q4"}[d.month]
    rows.append((d.strftime("%Y-%m-%d"), d.year, d.month, d.strftime("%B"), d.strftime("%b"),
                 d.replace(day=1).strftime("%Y-%m-%d"), d.year*100+d.month, "FY25-26", fyq,
                 int(d.isocalendar().week), d.strftime("%A"), d.dayofweek+1, int(d.dayofweek>=5),
                 int(d.day<=7), nm, ty, fl))
dim_date = pd.DataFrame(rows, columns=["date","year","month_num","month_name","month_short","month_start_date",
    "year_month_sort","fiscal_year","fiscal_quarter","iso_week","day_name","day_of_week_num","is_weekend",
    "is_salary_week","event_name","event_type","is_festive_period"])

f2 = fact.merge(dim_campaign[["campaign_id","platform"]], on="campaign_id")
f2["month_start_date"] = pd.to_datetime(f2.date).dt.to_period("M").dt.to_timestamp().dt.strftime("%Y-%m-%d")
act = f2.groupby(["month_start_date","platform"]).spend_inr.sum().reset_index()
act["planned"] = (act.spend_inr*rng.uniform(.9,1.1,len(act))/10000).round()*10000
mask = (act.month_start_date=="2025-10-01")&(act.platform=="Meta Ads"); act.loc[mask,"planned"]=(act.loc[mask,"spend_inr"]*.78/10000).round()*10000
budget = act[["month_start_date","platform","planned"]].rename(columns={"planned":"planned_spend_inr"})
budget["planned_spend_inr"]=budget.planned_spend_inr.astype(int)

# ---------------- write clean files ----------------
def w(df,name): df.to_csv(os.path.join(OUT,name),index=False,quoting=csv.QUOTE_MINIMAL,lineterminator="\r\n")
fact_out = fact.copy(); fact_out["date"]=pd.to_datetime(fact_out.date).dt.strftime("%Y-%m-%d")
w(fact_out,"ad_performance_clean.csv"); w(dim_campaign,"dim_campaign.csv"); w(dim_city,"dim_city.csv")
w(dim_cat,"dim_product_category.csv"); w(dim_date,"dim_date.csv"); w(budget,"budget_plan.csv")

# ---------------- messy raw file ----------------
def inr(x):
    s=f"{x:.2f}"; whole,dec=s.split("."); neg=whole.startswith("-"); whole=whole.lstrip("-")
    if len(whole)>3:
        last3,rest=whole[-3:],whole[:-3]; parts=[]
        while len(rest)>2: parts.insert(0,rest[-2:]); rest=rest[:-2]
        if rest: parts.insert(0,rest)
        whole=",".join(parts)+","+last3
    return f"Rs. {'-' if neg else ''}{whole}.{dec}"
variants = {"Mumbai":["Mumbai","mumbai","Bombay","MUMBAI"],"Delhi NCR":["Delhi NCR","Delhi-NCR","New Delhi","delhi ncr","Gurgaon","Delhi"],
 "Bengaluru":["Bengaluru","Bangalore","BLR","bengaluru "],"Hyderabad":["Hyderabad","Hyd","hyderabad"],
 "Chennai":["Chennai","Madras","chennai "],"Pune":["Pune","pune"],"Kolkata":["Kolkata","Calcutta","KOLKATA"],
 "Ahmedabad":["Ahmedabad","Ahmd","ahmedabad "],"Jaipur":["Jaipur","jaipur"],"Lucknow":["Lucknow","LUCKNOW"]}
r = fact.copy(); N=len(r); stats={}
# outliers + negatives (before string conversion)
idx = rng.choice(N, 11, replace=False)
r.loc[idx[:6],"spend_inr"] *= 100;  stats["outlier_spend_x100"]=6
r.loc[idx[6:],"spend_inr"] *= -1;   stats["negative_spend"]=5
dmy = rng.random(N)<.30; stats["dd_mm_yyyy_dates"]=int(dmy.sum())
dt = pd.to_datetime(r.date)
r["report_date"] = np.where(dmy, dt.dt.strftime("%d-%m-%Y"), dt.dt.strftime("%Y-%m-%d"))
cv = rng.random(N)<.14; stats["city_name_variants"]=int(cv.sum())
r["city"] = [rng.choice(variants[x]) if v else x for x,v in zip(r.city,cv)]
cid = rng.random(N)
r["campaign_id"] = np.where(cid<.03, r.campaign_id.str.lower(), np.where(cid<.05, r.campaign_id+" ", r.campaign_id))
rs = rng.random(N)<.15; stats["spend_as_Rs_text"]=int(rs.sum())
r["spend_inr"] = [inr(x) if m else f"{x:.2f}" for x,m in zip(r.spend_inr,rs)]
rs2 = rng.random(N)<.10
r["gross_revenue_inr"] = [inr(x) if m else f"{x:.2f}" for x,m in zip(r.gross_revenue_inr,rs2)]
r["rto_revenue_inr"] = r.rto_revenue_inr.map(lambda x:f"{x:.2f}")
nul = rng.random(N)<.004; stats["null_clicks"]=int(nul.sum())
r["clicks"] = np.where(nul,"",r.clicks.astype(str))
for k in ["impressions","add_to_carts","orders","new_customer_orders","cod_orders","rto_orders"]: r[k]=r[k].astype(str)
raw = r[["report_date","campaign_id","city","impressions","clicks","spend_inr","add_to_carts","orders",
         "new_customer_orders","cod_orders","rto_orders","gross_revenue_inr","rto_revenue_inr"]]
dups = raw.sample(frac=.006, random_state=7); stats["exact_duplicate_rows"]=len(dups)
raw = pd.concat([raw,dups]).sort_index(kind="stable")
stats["raw_rows"]=len(raw); stats["clean_rows"]=N
w(raw,"raw_ad_performance_messy.csv")

# ---------------- diagnostics ----------------
cc = cdf.set_index("campaign_id"); catm = dim_cat.set_index("product_category")
x = fact.merge(dim_campaign[["campaign_id","campaign_name","platform","product_category"]], on="campaign_id")
x["net_rev"]=x.gross_revenue_inr-x.rto_revenue_inr
x["cm"]=x.product_category.map(catm.contribution_margin_pct); x["rc"]=x.product_category.map(catm.rto_logistics_cost_inr)
x["contrib"]=x.net_rev*x.cm - x.rto_orders*x.rc
g = x.groupby(["campaign_id","campaign_name"]).agg(spend=("spend_inr","sum"),gross=("gross_revenue_inr","sum"),net=("net_rev","sum"),
      contrib=("contrib","sum"),orders=("orders","sum"),rto=("rto_orders","sum")).reset_index()
g["roas"]=g.gross/g.spend; g["net_roas"]=g.net/g.spend; g["eff"]=g.contrib/g.spend; g["rto%"]=g.rto/g.orders*100
pd.set_option("display.width",200); pd.set_option("display.max_rows",100)
print(g.round(2).sort_values("eff").to_string(index=False))
tot=x[["spend_inr","gross_revenue_inr","net_rev","contrib"]].sum()
print("\nTOTAL spend Cr:",round(tot.spend_inr/1e7,2),"gross Cr:",round(tot.gross_revenue_inr/1e7,2),"ROAS",round(tot.gross_revenue_inr/tot.spend_inr,2),
      "net ROAS",round(tot.net_rev/tot.spend_inr,2),"profit after ads (L):",round((tot.contrib-tot.spend_inr)/1e5,1))
ci = x.groupby("city").agg(spend=("spend_inr","sum"),orders=("orders","sum"),rto=("rto_orders","sum"),net=("net_rev","sum"))
ci["cpa"]=ci.spend/ci.orders; ci["rto%"]=ci.rto/ci.orders*100; ci["net_roas"]=ci.net/ci.spend; print(ci.round(2))
pl = x.groupby("platform").agg(spend=("spend_inr","sum"),gross=("gross_revenue_inr","sum"),net=("net_rev","sum"),contrib=("contrib","sum"))
pl["roas"]=pl.gross/pl.spend; pl["net_roas"]=pl.net/pl.spend; pl["eff"]=pl.contrib/pl.spend; print(pl.round(2))
print(json.dumps(stats,indent=1))
json.dump(stats,open(os.path.join(OUT,"..","scripts","dq_stats.json"),"w"))
