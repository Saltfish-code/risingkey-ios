package com.uaes.key.data.json;

import java.util.List;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class WhiteResponse {
    private List<AsymListBean> asymList;
    private List<SymListBean> symList;

    public static class AsymListBean {
        private String deText;
        private String enText;
        private String kemth;

        public String getDeText() {
            return this.deText;
        }

        public String getEnText() {
            return this.enText;
        }

        public String getKemth() {
            return this.kemth;
        }

        public void setDeText(String str) {
            this.deText = str;
        }

        public void setEnText(String str) {
            this.enText = str;
        }

        public void setKemth(String str) {
            this.kemth = str;
        }
    }

    public static class SymListBean {
        private String deText;
        private String enText;
        private String kemth;

        public String getDeText() {
            return this.deText;
        }

        public String getEnText() {
            return this.enText;
        }

        public String getKemth() {
            return this.kemth;
        }

        public void setDeText(String str) {
            this.deText = str;
        }

        public void setEnText(String str) {
            this.enText = str;
        }

        public void setKemth(String str) {
            this.kemth = str;
        }
    }

    public List<AsymListBean> getAsymList() {
        return this.asymList;
    }

    public List<SymListBean> getSymList() {
        return this.symList;
    }

    public void setAsymList(List<AsymListBean> list) {
        this.asymList = list;
    }

    public void setSymList(List<SymListBean> list) {
        this.symList = list;
    }
}
